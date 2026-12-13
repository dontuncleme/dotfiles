#!/bin/sh
# Counts comment lines Claude adds during one reply. PostToolUse records each edit ("record"), and the
# Stop hook ("run") asks once for a second look when the reply added $limit or more.
input=$(cat)
session=$(printf '%s' "$input" | jq -r '.session_id')
queue="${TMPDIR:-/tmp}/claude-comments-$session"
limit=3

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

count_lines() {
    printf '%s\n' "$2" | grep -c -E "$1"
}

case "$1" in
    record)
        file=$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty')
        pattern=$(comment_pattern "$file")
        [ -n "$pattern" ] || exit 0

        # Edit replaces old_string, so comments it already had are not new.
        new=$(printf '%s' "$input" | jq -r '.tool_input | .content // .new_string // ([.edits[]?.new_string] | join("\n"))')
        old=$(printf '%s' "$input" | jq -r '.tool_input | .old_string // ([.edits[]?.old_string] | join("\n"))')
        added=$(($(count_lines "$pattern" "$new") - $(count_lines "$pattern" "$old")))
        [ "$added" -gt 0 ] && printf '%s\t%s\n' "$added" "$file" >>"$queue"
        exit 0
        ;;
    run)
        [ -f "$queue" ] || exit 0
        total=$(awk -F '\t' '{ n += $1 } END { print n }' "$queue")
        files=$(cut -f 2 "$queue" | sort -u | paste -sd ',' -)
        rm -f "$queue"

        [ "$(printf '%s' "$input" | jq -r '.stop_hook_active')" = true ] && exit 0
        [ "$total" -lt "$limit" ] && exit 0

        echo "This reply added $total comment lines ($files). Reread each one and delete those a reader could work out from the code." >&2
        exit 2
        ;;
esac
