#!/bin/sh
# Stop hook: asks once for a second look when the reply added $limit or more comment lines.
# post-edit.sh counts them per edit into the queue file this reads.
input=$(cat)
session=$(printf '%s' "$input" | jq -r '.session_id')
queue="${TMPDIR:-/tmp}/claude-comments-$session"
limit=6

case "$1" in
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
