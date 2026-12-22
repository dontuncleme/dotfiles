#!/bin/sh
# PreToolUse hook on Bash: checks git commit messages and asks before a commit lands on the main branch.
input=$(cat)
command=$(printf '%s' "$input" | jq -r '.tool_input.command // empty')
printf '%s' "$command" | grep -q -E '(^|[;&|([:space:]])git([[:space:]]+-[cC][[:space:]]+[^[:space:]]+|[[:space:]]+--[a-z-]+(=[^[:space:]]+)?)*[[:space:]]+commit([[:space:]]|$)' || exit 0

# Covers -m, -am, --message=, quoted or not, and the heredoc forms -m "$(cat <<'EOF' ...)" and -F - <<EOF.
# With no message found (-F <file>, --no-edit) there is nothing to check.
# Only the text after "git commit" is read: a heredoc before it writes some other file.
subject=$(printf '%s' "$command" | perl -0777 -ne '
    s/^.*?(?:^|[;&|(\s])git(?:\s+-[cC]\s+\S+|\s+--[a-z-]+(?:=\S+)?)*\s+commit(?=\s|$)//s;
    my $heredoc = qr/<<-?\s*["\x27]?\w+["\x27]?\n(.*?)\n/s;
    if (/(?:\s-[a-zA-Z]*m|\s--message)(?:=|\s+)"?\$\(\s*cat\s*$heredoc/) { print $1 }
    elsif (/(?:\s-F|\s--file)(?:=|\s*)-\s*$heredoc/) { print $1 }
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
