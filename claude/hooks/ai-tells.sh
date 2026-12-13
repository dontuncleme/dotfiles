#!/bin/sh
# PostToolUse hook: checks the text of the edit (new_string or content), not the rest of the file.
# Exit 2 sends stderr back to Claude as feedback.
input=$(cat)
file=$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty')

# Instruction files list the banned words on purpose.
case "$file" in
    */CLAUDE.md | */.claude/* | */claude/rules/* | */claude/hooks/*) exit 0 ;;
esac

text=$(printf '%s' "$input" | jq -r '.tool_input | .content // .new_string // ([.edits[]?.new_string] | join("\n"))')
words="leverag(e|es|ed|ing)|utiliz(e|es|ed|ing)|robust|seamless(ly)?|comprehensive|crucial|vital|essential|pivotal|it's worth noting|it's important to note|at its core|delve into|moreover|furthermore|additionally|notably|in summary|I hope this helps"

debug_calls='console\.log\(|debugger;|binding\.pry|breakpoint\(\)|dbg!\('

found=$({
    printf '%s' "$text" | grep -o '—'
    printf '%s' "$text" | grep -o -i -w -E "$words"
    # BSD grep has no Unicode ranges, so perl finds the emoji. Plain symbols like ✓ ✗ ★ ⚠ only count
    # when followed by the emoji variation selector U+FE0F.
    printf '%s' "$text" | perl -CS -ne 'print "$&\n" while /[\x{1F300}-\x{1FAFF}\x{2705}\x{274C}\x{274E}\x{2728}\x{2753}-\x{2755}\x{2757}\x{2B50}]|.\x{FE0F}/g'
} | sort -u | paste -sd ',' -)

# Tests and fixtures print on purpose. Logs tagged [DEBUG-...] are deliberate probes, removed later with one grep.
case "$file" in
    *.test.* | *.spec.* | */__tests__/* | */tests/* | */fixtures/*) leftovers= ;;
    *) leftovers=$(printf '%s' "$text" | grep -v -F '[DEBUG-' | grep -o -E "$debug_calls" | sort -u | paste -sd ',' -) ;;
esac
[ -z "$found$leftovers" ] && exit 0

[ -n "$found" ] && echo "AI tells in $file: $found. Rewrite per the No AI Tells rules in CLAUDE.md." >&2
[ -n "$leftovers" ] && echo "Debug leftovers in $file: $leftovers. Remove them unless I asked for logging." >&2
exit 2
