#!/bin/sh
# SessionEnd hook: removes this session's queue and mark files. The Stop hooks clear them,
# but a session closed mid-reply never reaches Stop and would leave them in $TMPDIR.
session=$(jq -r '.session_id // empty')
[ -z "$session" ] && exit 0
tmp=${TMPDIR:-/tmp}
rm -f "$tmp/claude-format-$session" "$tmp/claude-comments-$session" "$tmp/claude-unverified-$session"
