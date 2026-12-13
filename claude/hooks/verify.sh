#!/bin/sh
# Asks for a check when a reply changed code but ran no test, build or lint after the last change.
# A code edit leaves a mark file, a check command removes it, and Stop blocks once if it is still there.
input=$(cat)
session=$(printf '%s' "$input" | jq -r '.session_id')
mark="${TMPDIR:-/tmp}/claude-unverified-$session"

# A check counts only where a command starts, after `cd x &&`, env assignments or a runner such as npx,
# so `git push -n` or `echo make` do not count.
is_check() {
    perl -0777 -ne '
        for (split /&&|\|\||[;|\n()]/) {
            s/^\s+//;
            s/^(\w+=\S*\s+)+//;
            s/^(rtk|npx|bunx|pnpm exec|uv run|poetry run|bundle exec|python3? -m)\s+//;
            $found = 1 if /^((npm|pnpm|yarn|bun)( run)? (test|build|lint|check|typecheck)|vitest|jest|playwright test|pytest|mypy|ruff|eslint|tsc|go (test|build|vet)|cargo (test|build|check|clippy)|swift (test|build)|xcodebuild|(\.\/)?gradlew?|mvn|rspec|rake|make|shellcheck|(ba|z)?sh -n|((ba|z)?sh )?(\.\/)?tests?\/\S*\.sh)(\s|$)/;
        }
        END { exit !$found }'
}

case "$1" in
    edit)
        case "$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty')" in
            *.js | *.jsx | *.ts | *.tsx | *.mjs | *.cjs | *.vue | *.svelte | *.swift | *.go | *.rs | *.java | *.kt | *.c | *.h | *.cc | *.cpp | *.hpp | *.cs | *.scala | *.dart | *.php | *.py | *.rb | *.pl | *.sh | *.bash | *.zsh | *.lua | *.sql)
                : >"$mark"
                ;;
        esac
        ;;
    bash)
        # PostToolUse only fires for a command that succeeded. A failing check goes to PostToolUseFailure and keeps the mark.
        printf '%s' "$input" | jq -r '.tool_input.command' | is_check && rm -f "$mark"
        exit 0
        ;;
    run)
        [ -f "$mark" ] || exit 0
        rm -f "$mark"
        [ "$(printf '%s' "$input" | jq -r '.stop_hook_active')" = true ] && exit 0

        echo "Code changed in this reply, but no test, build or lint ran after the last change. Run the project's check, or say why none applies." >&2
        exit 2
        ;;
esac
