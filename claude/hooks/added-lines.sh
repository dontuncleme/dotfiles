#!/bin/sh
# Stop hook (comments or tests): lists the comment or test lines Claude added and asks for a second look at them.
# SessionStart hook (baseline): marks the lines already in the git diff as seen, see added-lines.pl.
# Only lines still in the file count, so one added and then removed is skipped. The seen file keeps a line from
# coming back in every later reply of the session.
case "$1" in
    comments)
        advice="Reread the comments you added. A comment answers a question the next reader will have about this code: why it is
done this way, a tradeoff, a gotcha. It is not a report about your change. If it says what a function, variable or
parameter is or does, rename that and delete the comment. Section banners and docstrings on obvious functions go too.
If no reader would ask, delete it. Keep the ones you need short and in the tone of the comments already in the file."
        ;;
    tests)
        advice="You added new tests. Each one runs its setup again and makes the suite slower. For each, find an existing test
with the same setup and put the new check there as one more step or assertion. Keep a new test only if none fits."
        ;;
    baseline) ;;
    *)
        echo "added-lines.sh: unknown mode \"$1\", expected comments, tests or baseline." >&2
        exit 1
        ;;
esac

input=$(cat)
session=$(printf '%s' "$input" | jq -r '.session_id')
cwd=$(printf '%s' "$input" | jq -r '.cwd // empty')
root=$([ -n "$cwd" ] && git -C "$cwd" rev-parse --show-toplevel 2>/dev/null)
here=$(cd "$(dirname "$0")" && pwd)
tmp=${TMPDIR:-/tmp}

if [ "$1" = baseline ]; then
    for kind in comments tests; do
        perl "$here/added-lines.pl" "$kind" baseline "$tmp/claude-$kind-seen-$session" "$root" </dev/null
    done
    exit 0
fi

queue="$tmp/claude-$1-$session"
pending=$(cat "$queue" 2>/dev/null)
rm -f "$queue"

[ "$(printf '%s' "$input" | jq -r '.stop_hook_active')" = true ] && exit 0

fresh=$(printf '%s\n' "$pending" | perl "$here/added-lines.pl" "$1" run "$tmp/claude-$1-seen-$session" "$root")
[ -z "$fresh" ] && exit 0

printf '%s\n%s\n' "$advice" "$fresh" >&2
exit 2
