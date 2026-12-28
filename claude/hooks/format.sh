#!/bin/sh
# Stop hook: formats files Claude edited, once per reply. Formatting after every edit would change the file
# under Claude's feet and break its next Edit, so post-edit.sh only queues the path.
# Prettier only runs from the project's own node_modules, so it uses that project's version and config.
input=$(cat)
session=$(printf '%s' "$input" | jq -r '.session_id')
queue="${TMPDIR:-/tmp}/claude-format-$session"

find_up() {
    dir=$2
    while [ "$dir" != / ]; do
        [ -e "$dir/$1" ] && echo "$dir/$1" && return
        dir=$(dirname "$dir")
    done
}

format_file() {
    file=$1
    [ -f "$file" ] || return 0

    case "$file" in
        *.sh)
            # Without an .editorconfig shfmt falls back to tabs and rewrites every line of a space-indented file.
            command -v shfmt >/dev/null && [ -n "$(find_up .editorconfig "$(dirname "$file")")" ] && shfmt -w "$file"
            ;;
        *.swift)
            command -v swiftformat >/dev/null && swiftformat --quiet "$file"
            ;;
        *.js | *.jsx | *.ts | *.tsx | *.css | *.json | *.md)
            prettier=$(find_up node_modules/.bin/prettier "$(dirname "$file")")
            # Prettier reads .prettierignore from the current folder only, and the session may be in a subfolder.
            [ -n "$prettier" ] && (cd "${prettier%/node_modules/.bin/prettier}" && "$prettier" --write --log-level warn "$file")
            ;;
    esac

    return 0
}

case "$1" in
    run)
        [ -f "$queue" ] || exit 0
        sort -u "$queue" | while read -r file; do format_file "$file"; done
        rm -f "$queue"
        ;;
esac
