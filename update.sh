#!/bin/bash

# The relative paths below assume the repo root, wherever the script is started from
cd "$(dirname "$0")" || exit 1

# Homebrew
if command -v brew >/dev/null 2>&1; then
    brew update
    brew upgrade
    brew bundle --file=./homebrew/Brewfile
    brew cleanup
fi

# Zsh
if [ -f "$HOME/.dotfiles/zsh/.zshrc" ]; then
    ln -sf "$HOME/.dotfiles/zsh/.zshrc" "$HOME"
fi

# Starship
if command -v starship >/dev/null 2>&1; then
    mkdir -p "$HOME/.config"
    ln -sf "$HOME/.dotfiles/starship/starship.toml" "$HOME/.config"
fi

# Neovim
if command -v nvim >/dev/null 2>&1; then
    mkdir -p "$HOME/.config"
    ln -sfn "$HOME/.dotfiles/nvim" "$HOME/.config/nvim"
fi

# git config
if [ -f "$HOME/.dotfiles/git/.gitconfig" ]; then
    ln -sf "$HOME/.dotfiles/git/.gitconfig" "$HOME"
fi

# rtk
if command -v rtk >/dev/null 2>&1; then
    mkdir -p "$HOME/Library/Application Support/rtk"
    ln -sf "$HOME/.dotfiles/rtk/config.toml" "$HOME/Library/Application Support/rtk/config.toml"
fi

# Claude
if [ -f "$HOME/.dotfiles/claude/CLAUDE.md" ]; then
    mkdir -p "$HOME/.claude"
    ln -sf "$HOME/.dotfiles/claude/CLAUDE.md" "$HOME/.claude/CLAUDE.md"
    ln -sf "$HOME/.dotfiles/claude/settings.json" "$HOME/.claude/settings.json"
    ln -sf "$HOME/.dotfiles/claude/statusline-command.sh" "$HOME/.claude/statusline-command.sh"
    rm -rf "$HOME/.claude/skills" "$HOME/.claude/commands" "$HOME/.claude/rules" "$HOME/.claude/agents"
    ln -sfn "$HOME/.dotfiles/claude/skills" "$HOME/.claude/skills"
    ln -sfn "$HOME/.dotfiles/claude/commands" "$HOME/.claude/commands"
    ln -sfn "$HOME/.dotfiles/claude/rules" "$HOME/.claude/rules"
    ln -sfn "$HOME/.dotfiles/claude/agents" "$HOME/.claude/agents"
fi

# Rex key bindings and actions
if [ -f "$HOME/.dotfiles/rex/init.lua" ]; then
    mkdir -p "$HOME/.config/rex"
    ln -sf "$HOME/.dotfiles/rex/init.lua" "$HOME/.config/rex/init.lua"
fi

# Update dotfiles repository
git pull origin "$(git rev-parse --abbrev-ref HEAD)"

# Claude skills: after the pull so a newly listed skill is installed in the same run
./claude/install-skills.sh

# Rex: after the pull so the import gets the newest snapshot. A running Rex
# keeps its settings in memory and would write them back over the import.
pgrep -xq Rex
rex_status=$?
if [ "$rex_status" -eq 1 ]; then
    defaults import com.superlogical.rex "$HOME/.dotfiles/rex/com.superlogical.rex.plist"
else
    echo "Rex is running or pgrep failed, skipped settings import. Quit Rex and run:"
    echo "  defaults import com.superlogical.rex \"\$HOME/.dotfiles/rex/com.superlogical.rex.plist\""
fi
