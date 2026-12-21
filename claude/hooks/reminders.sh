#!/bin/sh
# PostToolUse hook: after an edit, adds the notes a project keeps in .claude/reminders for that file.
# Each line there is "<glob> [<glob>...]: <note>", globs relative to the folder holding .claude/ and matched like
# a shell case pattern, so * also crosses /. Blank lines and lines starting with # are skipped.
# It adds context and blocks nothing, so it fires on every matching edit.
file=$(jq -r '.tool_input.file_path // empty')
# The walk up below ends at /, which a relative path never reaches: dirname . is . again.
case "$file" in /*) ;; *) exit 0 ;; esac

# The nearest .claude/reminders above the file wins. ~/.claude is Claude's own folder, not a project.
dir=$(dirname "$file")
while [ ! -f "$dir/.claude/reminders" ] || [ "$dir" = "$HOME" ]; do
    [ "$dir" = / ] && exit 0
    dir=$(dirname "$dir")
done
path=${file#"$dir"/}

# The globs are split unquoted, so without set -f the shell would expand them against the current folder.
set -f
notes=''
while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in '' | '#'*) continue ;; esac
    note=${line#*: }
    for glob in ${line%%: *}; do
        # shellcheck disable=SC2254 # matching $glob as a pattern is the point
        case "$path" in $glob)
            notes="$notes${notes:+
}$note"
            break
            ;;
        esac
    done
done <"$dir/.claude/reminders"
[ -z "$notes" ] && exit 0

jq -n --arg notes "$notes" '{hookSpecificOutput: {hookEventName: "PostToolUse", additionalContext: $notes}}'
