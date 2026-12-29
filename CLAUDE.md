# CLAUDE.md

## Overview

macOS dotfiles repo. Configs for Homebrew, Zsh (zinit + OhMyZsh snippets), Starship prompt, Neovim (LazyVim), Rex terminal, Git, and Claude. Symlinked into place, except the Brewfile (used in place) and Rex app settings (imported with `defaults import`).

Everything here is global for this Mac, and `claude/` is the Claude harness for every project on it. Judge each change to rules, hooks, agents, commands or settings by how it works in other repos, with other languages and tools. What only makes sense for this repo goes in this file, `.claude/` or `tests/`.

## Commands

- `./install.sh` - first-time setup: installs Homebrew, packages, creates all symlinks
- `./update.sh` - updates Homebrew packages, refreshes symlinks, pulls latest dotfiles, updates third-party Claude skills
- `tests/run.sh` - static checks for scripts and configs, run by CI on PRs and pushes to trunk

## Structure

Each tool gets its own directory with config files that get symlinked to their expected locations:

| Directory | Config file | Symlink target |
| --- | --- | --- |
| `homebrew/` | `Brewfile` | used in-place by `brew bundle` |
| `zsh/` | `.zshrc` | `~/` |
| `starship/` | `starship.toml` | `~/.config/` |
| `nvim/` | (dir, LazyVim) | `~/.config/nvim` |
| `git/` | `.gitconfig` | `~/` |
| `rtk/` | `config.toml` | `~/Library/Application Support/rtk/` |
| `claude/` | `CLAUDE.md` | `~/.claude/CLAUDE.md` |
| `claude/` | `settings.json` | `~/.claude/settings.json` |
| `claude/` | `statusline-command.sh` | `~/.claude/statusline-command.sh` |
| `claude/skills/` | (dir) | `~/.claude/skills/` |
| `claude/commands/` | (dir) | `~/.claude/commands/` |
| `claude/rules/` | (dir) | `~/.claude/rules/` |
| `claude/agents/` | (dir) | `~/.claude/agents/` |
| `claude/hooks/` | `*.sh`, `*.pl` | not symlinked, `settings.json` calls them by `$HOME/.dotfiles/claude/hooks/` path |
| `rex/` | `init.lua` | `~/.config/rex/` |
| `rex/` | `com.superlogical.rex.plist` | imported with `defaults import` (not symlinked), refreshed by `rex/export.sh` |

## Key details

- `zsh/functions/*.zsh` are not symlinked: `.zshrc` sources every file there straight from the repo, so a new file loads with no other change
- `zsh/.private.zsh` is gitignored - private env vars/secrets go there (`.private.zsh.default` is the template)
- Git identity is gitignored: `.gitconfig` unconditionally includes `git/config-local.inc` (per-folder `includeIf` rules), which points to `git/config-personal.inc` / `git/config-work.inc`. Each has a `.default` template to copy and fill on a new machine
- Zsh plugin manager is zinit (not OhMyZsh directly), but loads OMZL/OMZP snippets
- Claude plugins restore from `settings.json` (`enabledPlugins` + `extraKnownMarketplaces`) on first launch - not vendored
- `claude/skills/` is gitignored except our own `ui-cleanup` (each own skill needs a `!` line in `.gitignore`): third-party skills (`emilkowalski/skills`, plus `diagnosing-bugs` and `grilling` from `mattpocock/skills`) come from the `skills` CLI via `claude/install-skills.sh` (run by `install.sh` and `update.sh`). Sources are tracked in `~/.agents/.skill-lock.json`. Adding a skill source means adding a line to `claude/install-skills.sh`
- `.claude/reminders` lists follow-up notes for this repo, which the global `claude/hooks/reminders.sh` adds after an edit to a matching file. Any project can keep one
- Main branch: `trunk`
