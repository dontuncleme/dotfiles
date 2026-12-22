#!/bin/sh
# PostToolUse hook on Bash: runs the Edit hooks on files a command changed, like sed -i or a heredoc.
# Claude Code lists them in tool_response.bashEditDiff, in auto mode by default and only inside a git repo. The list is
# best effort: a diff comes for up to 5 files, the rest are only marked for format.sh and verify.sh.
# verify.sh runs last and from here: as a hook of its own it would race with post-edit.sh over the same mark file.
input=$(cat)
here=$(cd "$(dirname "$0")" && pwd)

events=$(printf '%s' "$input" | jq -c '
    .session_id as $session
    | .tool_response.bashEditDiff? // empty
    | .files as $diffs
    | .changedFiles[]? as $path
    | (first($diffs[]? | select(.filePath == $path)) // {}) as $diff
    | [$diff.hunks[]?.lines[]] as $lines
    | {
        session_id: $session,
        tool_input: {
            file_path: $path,
            old_string: ([$lines[] | select(startswith("-")) | .[1:]] | join("\n")),
            new_string: ([$lines[] | select(startswith("+")) | .[1:]] | join("\n"))
        },
        diff: $diff
    }')

# deps.sh compares a manifest on disk with the text about to be written. Here the edit already happened, so it gets
# a copy of the old file, rebuilt by undoing the diff.
added_dependency() {
    file=$1
    case "${file##*/}" in
        package.json | Brewfile | Gemfile | requirements*.txt | go.mod | Cargo.toml | pyproject.toml | Package.swift) ;;
        *) return 0 ;;
    esac
    printf '%s' "$2" | jq -e '.diff.created or .diff.hunks' >/dev/null || return 0

    copy=$(mktemp -d "${TMPDIR:-/tmp}/claude-bash-edits.XXXXXX") || return 1
    printf '%s' "$2" | jq -j --rawfile new "$file" '
        if .diff.created then ""
        else reduce (.diff.hunks | reverse[]) as $hunk ($new | split("\n");
            ([$hunk.newStart - 1, 0] | max) as $start
            | .[:$start] + [$hunk.lines[] | select(test("^[ -]")) | .[1:]] + .[$start + $hunk.newLines:])
            | join("\n")
        end' >"$copy/${file##*/}"
    jq -n --arg file "$copy/${file##*/}" --rawfile new "$file" '{tool_input: {file_path: $file, content: $new}}' |
        sh "$here/deps.sh" | jq -r '.hookSpecificOutput.permissionDecisionReason + " If I did not approve it, undo it and ask."'
    rm -rf "$copy"
}

problems='' notes=''
while IFS= read -r event; do
    file=$(printf '%s' "$event" | jq -r '.tool_input.file_path')
    [ -f "$file" ] || continue

    problems="$problems$(printf '%s' "$event" | sh "$here/post-edit.sh" 2>&1)
$(added_dependency "$file" "$event" 2>&1)
"
    notes="$notes$(printf '%s' "$event" | sh "$here/reminders.sh" | jq -r '.hookSpecificOutput.additionalContext')
"
done <<EOF
$events
EOF

printf '%s' "$input" | sh "$here/verify.sh" bash

problems=$(printf '%s' "$problems" | grep .)
notes=$(printf '%s' "$notes" | awk 'NF && !seen[$0]++')

if [ -n "$problems" ]; then
    printf '%s\n' "$problems" "$notes" >&2
    exit 2
fi
[ -z "$notes" ] && exit 0

jq -n --arg notes "$notes" '{hookSpecificOutput: {hookEventName: "PostToolUse", additionalContext: $notes}}'
