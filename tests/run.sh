#!/bin/bash
# Static checks for the dotfiles. Run from anywhere: tests/run.sh
cd "$(dirname "$0")/.." || exit 1

failed=0

check() {
    local name=$1 output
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

# brew info fails on names that no longer exist, so renamed or removed packages show up here.
brewfile_packages_exist() {
    local brewfile=homebrew/Brewfile

    for tap in $(brew bundle list --tap --file="$brewfile"); do
        brew tap "$tap" >/dev/null || return 1
    done

    # brew bundle trusts entries marked "trusted: true" on install, and taps are untrusted otherwise.
    local type name
    while read -r type name; do
        brew trust "--$type" "$name" >/dev/null || return 1
    done < <(sed -nE 's/^(brew|cask) "([^"]+)".*trusted: true.*/\1 \2/p' "$brewfile" | sed 's/^brew /formula /')

    brew bundle list --formula --file="$brewfile" | xargs brew info --formula >/dev/null || return 1
    brew bundle list --cask --file="$brewfile" | xargs brew info --cask >/dev/null
}

# starship exits 0 on unknown keys and only prints a warning. It skips warnings already
# logged to its cache dir, so give it an empty one or repeat runs pass silently.
starship_config_known_keys() {
    local cache warnings
    cache=$(mktemp -d)
    warnings=$(STARSHIP_CACHE=$cache STARSHIP_CONFIG=starship/starship.toml starship print-config 2>&1 >/dev/null | grep WARN)
    rm -rf "$cache"

    [ -z "$warnings" ] || { echo "$warnings"; return 1; }
}

# Included git files are gitignored, so each one needs a .default template in the repo.
git_includes_have_templates() {
    local missing=0
    for path in $(grep -ho 'path = ~/.dotfiles/[^ ]*' git/.gitconfig git/*.default | sed 's|path = ~/.dotfiles/||'); do
        [ -e "$path" ] || [ -e "$path.default" ] || { echo "no file or template: $path"; missing=1; }
    done

    return $missing
}

statusline_renders() {
    local rendered
    rendered=$(echo '{"model":{"display_name":"TestModel"},"workspace":{"current_dir":"."},
        "context_window":{"used_percentage":42,"context_window_size":200000},
        "cost":{"total_cost_usd":1.5,"total_duration_ms":90000}}' | sh claude/statusline-command.sh) || return 1

    if echo "$rendered" | grep -q 'TestModel' && echo "$rendered" | grep -q '84K/200K 42%'; then
        return 0
    fi

    echo "$rendered"
    return 1
}

for script in install.sh update.sh rex/export.sh; do
    check "bash syntax: $script" bash -n "$script"
done
check "sh syntax: claude/statusline-command.sh" sh -n claude/statusline-command.sh
for file in zsh/.zshrc zsh/functions/*.zsh; do
    check "zsh syntax: $file" zsh -n "$file"
done

check "json: claude/settings.json" jq empty claude/settings.json
check "plist: rex/com.superlogical.rex.plist" plutil -lint rex/com.superlogical.rex.plist
check "toml: starship/starship.toml" python3 -I -c 'import sys, tomllib; tomllib.load(open(sys.argv[1], "rb"))' starship/starship.toml
check "gitconfig: git/.gitconfig" git config --file git/.gitconfig --list
check "ruby syntax: homebrew/Brewfile" ruby -c homebrew/Brewfile
for template in git/*.default; do
    check "gitconfig: $template" git config --file "$template" --list
done

check "link sources exist" link_sources_exist
check "install.sh and update.sh link same files" scripts_link_same_files
check "statusline renders" statusline_renders
check "git includes have templates" git_includes_have_templates
check "starship config has no unknown keys" starship_config_known_keys
check "brewfile packages exist" brewfile_packages_exist

exit $failed
