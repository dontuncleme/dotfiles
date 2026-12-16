#!/bin/sh
# PostToolUse hook on Edit|Write|MultiEdit: every per-edit check in one jq and one perl.
# Queues the file for format.sh and comments.sh, marks code edits for verify.sh, and exits 2
# with AI tells, debug calls or added skip markers.
input=$(cat)
unit=$(printf '\037')

# A Write over an existing file has no old_string, so the file's old content (originalFile) stands in.
# Without it the whole file would look newly added, so "blind" turns off the comment and marker scans.
data=$(printf '%s' "$input" | jq -j '
    (if (.tool_response | type) == "object" then .tool_response else {} end) as $response
    | (.tool_input.old_string // ([.edits[]?.old_string] | join("\n"))) as $old
    | ($old == "" and $response.type == "update") as $overwrite
    | [
        (.tool_input.file_path // ""),
        (.session_id // ""),
        (if $overwrite and $response.originalFile == null then "1" else "0" end),
        (.tool_input | .content // .new_string // ([.edits[]?.new_string] | join("\n"))),
        (if $overwrite then $response.originalFile // "" else $old end)
    ] | join("\u001f")')
file=${data%%"$unit"*}
rest=${data#*"$unit"}
session=${rest%%"$unit"*}
rest=${rest#*"$unit"}
blind=${rest%%"$unit"*}
texts=${rest#*"$unit"}

# Scratchpad scripts are throwaway: no project check covers them and no one reads them later.
case "$file" in */tmp/claude-*/scratchpad/*) exit 0 ;; esac

comment_pattern() {
    case "$1" in
        *.js | *.jsx | *.ts | *.tsx | *.mjs | *.cjs | *.swift | *.go | *.rs | *.java | *.kt | *.c | *.h | *.cc | *.cpp | *.hpp | *.cs | *.scala | *.dart | *.php | *.css | *.scss)
            echo '^[[:space:]]*(//|/\*|\*([[:space:]]|/|$))'
            ;;
        *.sh | *.bash | *.zsh | *.py | *.rb | *.pl | *.yml | *.yaml | *.toml)
            echo '^[[:space:]]*#([^!]|$)'
            ;;
        *.sql | *.lua | *.hs)
            echo '^[[:space:]]*--'
            ;;
    esac
}

if [ -n "$session" ] && [ -n "$file" ]; then
    printf '%s\n' "$file" >>"${TMPDIR:-/tmp}/claude-format-$session"

    case "$file" in
        *.js | *.jsx | *.ts | *.tsx | *.mjs | *.cjs | *.vue | *.svelte | *.swift | *.go | *.rs | *.java | *.kt | *.c | *.h | *.cc | *.cpp | *.hpp | *.cs | *.scala | *.dart | *.php | *.py | *.rb | *.pl | *.sh | *.bash | *.zsh | *.lua | *.sql)
            : >"${TMPDIR:-/tmp}/claude-unverified-$session"
            ;;
    esac
fi

# Instruction files list the banned words on purpose, and the hooks list the skip markers.
tells=1
case "$file" in
    */CLAUDE.md | */.claude/* | */claude/rules/* | */claude/hooks/*) tells=0 ;;
esac

# Tests and fixtures print on purpose. Logs tagged [DEBUG-...] are deliberate probes, removed later with one grep.
debug=$tells
case "$file" in
    *.test.* | *.spec.* | */__tests__/* | */tests/* | */fixtures/*) debug=0 ;;
esac

markers=1
case "$file" in */claude/hooks/*) markers=0 ;; esac

comments=$(comment_pattern "$file")
[ "$blind" = 1 ] && markers=0 comments=

found='' leftovers='' added_markers='' added_comments=0
here=$(cd "$(dirname "$0")" && pwd)
results=$(printf '%s' "$texts" | perl -CS "$here/post-edit.pl" "$comments" "$tells" "$debug" "$markers") || {
    echo "post-edit.pl failed, so none of the edit checks ran." >&2
    exit 1
}
while IFS= read -r line; do
    case "$line" in
        T:*) found=${line#T:} ;;
        D:*) leftovers=${line#D:} ;;
        C:*) added_comments=${line#C:} ;;
        W:*) added_markers=${line#W:} ;;
    esac
done <<EOF
$results
EOF

[ -n "$session" ] && [ "$added_comments" -gt 0 ] && printf '%s\t%s\n' "$added_comments" "$file" >>"${TMPDIR:-/tmp}/claude-comments-$session"

[ -z "$found$leftovers$added_markers" ] && exit 0

[ -n "$found" ] && echo "AI tells in $file: $found. Rewrite per the No AI Tells rules in CLAUDE.md." >&2
[ -n "$leftovers" ] && echo "Debug leftovers in $file: $leftovers. Remove them unless I asked for logging." >&2
[ -n "$added_markers" ] && echo "Edit to $file adds $added_markers. That weakens a test or linter: fix the code instead, or tell me why it must stay." >&2
exit 2
