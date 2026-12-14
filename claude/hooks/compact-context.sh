#!/bin/sh
# SessionStart hook for source "compact": the summary can drop where the work stood,
# so this restates the branch, last commit and uncommitted files right after compaction.
dir=$(jq -r '.cwd')
git -C "$dir" rev-parse --is-inside-work-tree >/dev/null 2>&1 || exit 0

branch=$(git -C "$dir" branch --show-current)
last=$(git -C "$dir" --no-pager log -1 --format='%h %s' 2>/dev/null)
all=$(git -C "$dir" status --short)
status=$(printf '%s\n' "$all" | head -n 30)
extra=$(($(printf '%s\n' "$all" | wc -l) - 30))
[ "$extra" -gt 0 ] && status="$status
... ($extra more)"

jq -n --arg b "${branch:-detached HEAD}" --arg l "${last:-none}" --arg s "${status:-clean}" '{hookSpecificOutput: {
    hookEventName: "SessionStart",
    additionalContext: "Repo state after compaction.\nBranch: \($b)\nLast commit: \($l)\nUncommitted files:\n\($s)"}}'
