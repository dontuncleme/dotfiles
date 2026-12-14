#!/bin/sh
# PreToolUse hook on Bash: asks before recursive force deletes, piping a download into a shell, and sudo.
# git push and friends are already covered by the ask list in settings.json.
input=$(cat)
command=$(printf '%s' "$input" | jq -r '.tool_input.command // empty')

risk=$(printf '%s' "$command" | perl -0777 -ne '
    my $start = qr/(?:^|[;&|(`]|\$\()\s*(?:rtk\s+)?/;
    print "recursive force delete\n" if /$start(?:\\?\/\S*\/)?rm\b(?=[^;&|\n]*\s(?:-[a-zA-Z]*r|--recursive))(?=[^;&|\n]*\s(?:-[a-zA-Z]*f|--force))/;
    print "download piped into a shell\n" if /\b(?:curl|wget)\b[^;&\n]*\|\s*(?:sudo\s+)?(?:ba|z|da|k)?sh\b/;
    print "shell run on a downloaded script\n" if /\b(?:ba|z|da|k)?sh\s+(?:-c\s+["\x27]?\$\(|<\()\s*(?:curl|wget)\b/;
    print "sudo\n" if /$start sudo\b/x;
' | sort -u | paste -sd ',' -)
[ -z "$risk" ] && exit 0

jq -n --arg r "$risk" '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "ask",
    permissionDecisionReason: "This command does a risky thing: \($r). Confirm before it runs."}}'
