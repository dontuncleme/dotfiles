#!/bin/sh
# PostToolUse hook: flags skip and disable markers an edit adds. A failing test or lint means fixing the code.
input=$(cat)
file=$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty')

# The hooks list these markers on purpose.
case "$file" in */claude/hooks/*) exit 0 ;; esac

new=$(printf '%s' "$input" | jq -r '.tool_input | .content // .new_string // ([.edits[]?.new_string] | join("\n"))')
old=$(printf '%s' "$input" | jq -r '.tool_input | .old_string // ([.edits[]?.old_string] | join("\n"))')

markers() {
    printf '%s\n' "$1" | perl -ne 'print "$&\n" while /\.(skip|only)\(|\bx(it|describe|test)\(|\@pytest\.mark\.(skip|xfail)|\@unittest\.skip|\bXCTSkip|eslint-disable[a-z-]*|\@ts-(ignore|nocheck|expect-error)|#\s*noqa|#\s*type:\s*ignore|swiftlint:disable|shellcheck disable|rubocop:disable|#\[allow\(\w+\)\]|\/\/\s*nolint/g'
}

# Old markers are listed first, so each one cancels a matching marker the edit only carried over.
added=$({
    markers "$old" | sed 's/^/-/'
    markers "$new" | sed 's/^/+/'
} | awk '/^-/ { kept[substr($0, 2)]++; next } { m = substr($0, 2); if (kept[m] > 0) kept[m]--; else print m }' | sort -u | paste -sd ',' -)
[ -z "$added" ] && exit 0

echo "Edit to $file adds $added. That weakens a test or linter: fix the code instead, or tell me why it must stay." >&2
exit 2
