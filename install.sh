#!/bin/bash

# The relative paths below assume the repo root, wherever the script is started from
cd "$(dirname "$0")" || exit 1

# Homebrew
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
eval "$(/opt/homebrew/bin/brew shellenv)"
brew bundle --file=./homebrew/Brewfile

# Zsh
chsh -s /bin/zsh
ln -sf "$HOME/.dotfiles/zsh/.zshrc" "$HOME"

# Starship
mkdir -p "$HOME/.config"
ln -sf "$HOME/.dotfiles/starship/starship.toml" "$HOME/.config"

# Neovim (LazyVim installs its plugins on first launch)
ln -sfn "$HOME/.dotfiles/nvim" "$HOME/.config/nvim"

# git config
ln -sf "$HOME/.dotfiles/git/.gitconfig" "$HOME"

# rtk: keeps the git and gh commands that /ship runs out of its rewrites
mkdir -p "$HOME/Library/Application Support/rtk"
ln -sf "$HOME/.dotfiles/rtk/config.toml" "$HOME/Library/Application Support/rtk/config.toml"

# Claude
curl -fsSL https://claude.ai/install.sh | bash
mkdir -p "$HOME/.claude"
ln -sf "$HOME/.dotfiles/claude/CLAUDE.md" "$HOME/.claude/CLAUDE.md"
ln -sf "$HOME/.dotfiles/claude/settings.json" "$HOME/.claude/settings.json"
ln -sf "$HOME/.dotfiles/claude/statusline-command.sh" "$HOME/.claude/statusline-command.sh"
# Skills, commands, rules and agents: dir symlinks so anything in the repo shows up in ~/.claude.
# Plugins themselves restore from settings.json (enabledPlugins + extraKnownMarketplaces) on first launch.
rm -rf "$HOME/.claude/skills" "$HOME/.claude/commands" "$HOME/.claude/rules" "$HOME/.claude/agents"
ln -sfn "$HOME/.dotfiles/claude/skills" "$HOME/.claude/skills"
ln -sfn "$HOME/.dotfiles/claude/commands" "$HOME/.claude/commands"
ln -sfn "$HOME/.dotfiles/claude/rules" "$HOME/.claude/rules"
ln -sfn "$HOME/.dotfiles/claude/agents" "$HOME/.claude/agents"
# Third-party skills are gitignored: the skills CLI installs them to ~/.agents/skills and links them into ~/.claude/skills.
# npx needs node, and fnm only gives one after its env is loaded here and a version is installed.
eval "$(fnm env --shell bash)"
fnm install --lts --use
# Skip package versions younger than 3 days: most malicious releases are pulled before then.
# It lives in ~/.npmrc, so every fnm Node version and every project gets it.
npm config set --location=user min-release-age 3
npx -y skills add emilkowalski/skills -g -a claude-code -y
npx -y skills add mattpocock/skills -g -a claude-code -y -s diagnosing-bugs grilling

# Rex: app settings (refresh the snapshot with rex/export.sh)
defaults import com.superlogical.rex "$HOME/.dotfiles/rex/com.superlogical.rex.plist"
