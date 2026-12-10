#!/bin/bash
# Static checks for the dotfiles. Run from anywhere: tests/run.sh
cd "$(dirname "$0")/.." || exit 1

failed=0

check() {
    local name=$1
    shift
    if output=$("$@" 2>&1); then
        echo "ok   $name"
    else
        echo "FAIL $name"
        echo "$output" | sed 's/^/     /'
        failed=1
    fi
}

# Repo paths that install.sh / update.sh link from, e.g. "zsh/.zshrc".
linked_paths() {
    grep -o '"$HOME/.dotfiles/[^"]*"' "$1" | sed 's|"$HOME/.dotfiles/||; s|"$||' | sort -u
}

link_sources_exist() {
    local missing=0
    for path in $(linked_paths install.sh) $(linked_paths update.sh); do
        [ -e "$path" ] || { echo "missing: $path"; missing=1; }
    done

    return $missing
}

# update.sh skips the Rex import on purpose, everything else should match.
scripts_link_same_files() {
    diff <(linked_paths install.sh | grep -v '^rex/') <(linked_paths update.sh)
}

statusline_renders() {
    local out
    out=$(echo '{"model":{"display_name":"TestModel"},"workspace":{"current_dir":"."},
        "context_window":{"used_percentage":42,"context_window_size":200000},
        "cost":{"total_cost_usd":1.5,"total_duration_ms":90000}}' | sh claude/statusline-command.sh) || return 1

    echo "$out" | grep -q 'TestModel' && echo "$out" | grep -q '84K/200K 42%' || { echo "$out"; return 1; }
}

for script in install.sh update.sh rex/export.sh; do
    check "bash syntax: $script" bash -n "$script"
done
check "sh syntax: claude/statusline-command.sh" sh -n claude/statusline-command.sh
check "zsh syntax: zsh/.zshrc" zsh -n zsh/.zshrc

check "json: claude/settings.json" jq empty claude/settings.json
check "plist: rex/com.superlogical.rex.plist" plutil -lint rex/com.superlogical.rex.plist
check "toml: starship/starship.toml" python3 -I -c 'import sys, tomllib; tomllib.load(open(sys.argv[1], "rb"))' starship/starship.toml
check "gitconfig: git/.gitconfig" git config --file git/.gitconfig --list
check "ruby syntax: homebrew/Brewfile" ruby -c homebrew/Brewfile

check "link sources exist" link_sources_exist
check "install.sh and update.sh link same files" scripts_link_same_files
check "statusline renders" statusline_renders

exit $failed
