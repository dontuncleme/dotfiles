#!/bin/sh
# PreToolUse hook on Bash: checks git commit messages and asks before a commit lands on the main branch.
input=$(cat)
command=$(printf '%s' "$input" | jq -r '.tool_input.command // empty')
printf '%s' "$command" | grep -q -E '(^|[;&|([:space:]])git([[:space:]]+-[cC][[:space:]]+[^[:space:]]+|[[:space:]]+--[a-z-]+(=[^[:space:]]+)?)*[[:space:]]+commit([[:space:]]|$)' || exit 0

# Covers -m, -am, --message=, quoted or not, and the heredoc form -m "$(cat <<'EOF' ...)".
# With no message found (-F, --no-edit) there is nothing to check.
subject=$(printf '%s' "$command" | perl -0777 -ne '
    if (/<<-?\s*["\x27]?\w+["\x27]?\n(.*?)\n/s) { print $1 }
    elsif (/(?:\s-[a-zA-Z]*m|\s--message)(?:=|\s+)(["\x27])(.*?)\1/s) { print $2 }
    elsif (/(?:\s-[a-zA-Z]*m|\s--message)(?:=|\s+)([^\s"\x27]\S*)/) { print $1 }' | head -n 1)

if [ -n "$subject" ]; then
    types='feat|fix|refactor|chore|docs|test|perf'
    problem=
    printf '%s' "$subject" | grep -q -E "^($types)(\([a-z0-9._/-]+\))?!?: [^ ]" ||
        problem="\"$subject\" is not <type>[scope]: <description> with type $types"
    [ ${#subject} -gt 72 ] && problem="${problem:+$problem, and }the subject is ${#subject} chars, limit 72"

    if [ -n "$problem" ]; then
        echo "Commit blocked: $problem." >&2
        exit 2
    fi
fi

# git -C <dir> commits in <dir>, which may not be the session's folder.
repo=$(printf '%s' "$command" | perl -ne 'print $1 and exit if /git(?:\s+-c\s+\S+)*\s+-C\s+["\x27]?([^\s"\x27]+)/')
branch=$(git -C "$(printf '%s' "$input" | jq -r '.cwd')" -C "${repo:-.}" branch --show-current 2>/dev/null)
case "$branch" in
    main | master | trunk)
        jq -n --arg b "$branch" '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "ask",
            permissionDecisionReason: "This commits straight to \($b). Make a branch first unless that is what you want."}}'
        ;;
esac
