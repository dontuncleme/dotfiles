#!/bin/sh
# PreToolUse hook: blocks an Edit, Write or Bash command whose text looks like a secret, before it runs.
# The message names only the kind of secret, so the value never lands in the transcript twice.
input=$(cat)
file=$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty')
text=$(printf '%s' "$input" | jq -r '.tool_input | .content // .new_string // .command // ([.edits[]?.new_string] | join("\n"))')

found=$(printf '%s\n' "$text" | perl -ne '
    print "private key\n" if /-----BEGIN [A-Z ]*PRIVATE KEY-----/;
    print "AWS access key\n" if /\b(AKIA|ASIA)[0-9A-Z]{16}\b/;
    print "GitHub token\n" if /\bgh[pousr]_[A-Za-z0-9]{36}\b|\bgithub_pat_\w{22,}/;
    print "GitLab token\n" if /\bglpat-[\w-]{20,}/;
    print "Slack token\n" if /\bxox[abprs]-[A-Za-z0-9-]{10,}/;
    print "Google API key\n" if /\bAIza[\w-]{35}\b/;
    print "sk- API key\n" if /(?<![\w-])sk-(?:(?:ant|proj)-[\w-]{20,}|[A-Za-z0-9]{32,})/;
    print "Stripe live key\n" if /(?<![A-Za-z0-9])[sr]k_live_[A-Za-z0-9]{24,}/;
    print "npm token\n" if /\bnpm_[A-Za-z0-9]{36}\b/;
' | sort -u | paste -sd ',' -)
[ -z "$found" ] && exit 0

echo "Blocked: ${file:-this command} looks like it holds a secret ($found). Read it from an env var or a gitignored file instead." >&2
exit 2
