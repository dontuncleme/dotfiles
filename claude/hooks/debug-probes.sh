#!/bin/sh
# Stop hook: holds the reply back once if lines tagged [DEBUG-...] were added since the last commit.
# On the second try stop_hook_active is true and the reply ends, so a probe kept on purpose costs one round.
input=$(cat)
[ "$(printf '%s' "$input" | jq -r '.stop_hook_active')" = true ] && exit 0

# From the repo root, untracked paths come out repo-relative like the diff, so the skip list below matches.
dir=$(git -C "$(printf '%s' "$input" | jq -r '.cwd')" rev-parse --show-toplevel 2>/dev/null) || exit 0
git -C "$dir" rev-parse --verify -q HEAD >/dev/null || exit 0

files=$({
    git -C "$dir" diff HEAD -U0 --no-color --src-prefix=a/ --dst-prefix=b/ |
        awk '/^\+\+\+ b\// { file = substr($0, 7); next } /^\+/ && index($0, "[DEBUG-") { print file }'
    git -C "$dir" ls-files -o --exclude-standard -z | (cd "$dir" && xargs -0 grep -l -F '[DEBUG-')
} | grep -v -E '(^|/)(CLAUDE\.md|\.claude/|claude/rules/|claude/hooks/)' | sort -u | paste -sd ',' -)
[ -z "$files" ] && exit 0

echo "Debug probes still in: $files. Remove them, or tell me why they stay." >&2
exit 2
