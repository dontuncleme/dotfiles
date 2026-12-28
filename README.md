# Dotfiles for macOS

This repository includes configuration for:

- [Homebrew](https://brew.sh/) - Package manager for macOS
- [zinit](https://github.com/zdharma-continuum/zinit) - Zsh plugin manager (loads OhMyZsh snippets)
- [Starship](https://starship.rs/) - Shell prompt
- [Neovim](https://neovim.io/) - Editor, set up with LazyVim
- [Rex](https://www.superlogical.com/rex) - Terminal multiplexer with persistent sessions
- [Git](https://git-scm.com/) - Shared config, per-folder identities and commit signing through 1Password
- [rtk](https://www.rtk-ai.app/) - CLI proxy that trims command output to save LLM tokens
- [Claude Code](https://code.claude.com/docs) - Anthropic's CLI for Claude

## Installation

Clone the repository:

```bash
git clone https://github.com/dontuncleme/dotfiles.git ~/.dotfiles && cd ~/.dotfiles
```

Run the installation script:

```bash
./install.sh
```

## Updating

`update.sh` upgrades the Homebrew packages, refreshes the symlinks, pulls the latest dotfiles and updates the third-party Claude skills:

```bash
./update.sh
```

## Configuration details

### Homebrew

`homebrew/Brewfile` lists every package, cask and app to install. `brew bundle` reads it straight from the repo.

### Zsh

- `.zshrc` - Main Zsh configuration. Uses [zinit](https://github.com/zdharma-continuum/zinit) for plugins and OhMyZsh (OMZL/OMZP) snippets
- `.private.zsh` - Private configuration (not tracked in git, template in `.private.zsh.default`)
- `functions/` - Shell functions, one per `.zsh` file. `.zshrc` sources every file there, so a new one loads on the next shell start

#### Functions

`ytd`, `ard` and `gbcr` ask their questions in [gum](https://github.com/charmbracelet/gum) menus.

- `ytd [url]` - downloads a video with yt-dlp. Without a link it asks for one. Defaults are the best quality, `~/Downloads` and the video's title as the file name. There's also an mp3-only option
- `ard [url]` - the aria2 version: link if you didn't pass one, folder, file name and number of connections. Leave the name empty to keep the one the server sends. No torrents or magnet links
- `gbc` - deletes local branches already merged into `origin/develop` (or the remote's default branch if there's no develop)
- `gbcr` - does the same on origin, but you pick the branches and confirm before anything is deleted. `gbcr -n` only prints the list

### Starship

The prompt config is `starship.toml`, symlinked to `~/.config/starship.toml`.

### Neovim

`nvim/` is a [LazyVim](https://www.lazyvim.org/) config, symlinked to `~/.config/nvim`. Plugins install on first launch. In a commit message buffer, `<leader>ag` asks Claude (Haiku) for five subject lines from the staged diff and lets you pick one.

### Rex

App settings live in `rex/com.superlogical.rex.plist`, imported with `defaults import` during install. Refresh the snapshot with `rex/export.sh`.

`rex/init.lua` is symlinked to `~/.config/rex/init.lua` and adds floating windows that open in the current pane's folder. Press `Ctrl+B`, then `G` for lazygit, `T` for a shell or `B` for btop. `Ctrl+B` twice sends one `Ctrl+B` to the terminal. Apply edits with `rex config reload`.

### Git

`install.sh` symlinks `git/.gitconfig` to `~/.gitconfig`. It holds the shared config with nothing sensitive in it, and pulls in a per-machine file for identity.

Identity (name, email, signing key) is never committed. Three gitignored files hold it, each with a `.default` template:

- `git/config-local.inc` has the `includeIf` rules mapping folders to an identity. Repeat a block per folder, and the last match wins.
- `git/config-personal.inc` and `git/config-work.inc` hold the `[user]` and signing config each rule points to.

On a fresh machine, copy each template and fill it in:

```bash
cp git/config-local.inc.default    git/config-local.inc     # edit folder rules
cp git/config-personal.inc.default git/config-personal.inc   # edit identity
cp git/config-work.inc.default     git/config-work.inc
```

#### [1Password signing and auth keys](https://www.1password.dev/ssh/get-started)

Both commit signing and SSH auth run through keys kept in 1Password. Turn on its SSH agent under Settings > Developer > "Use the SSH agent", and add your terminal to the authorized apps. Then point SSH at the agent in `~/.ssh/config`:

```text
Host *
    IdentityAgent "~/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"
```

The agent hands SSH every key it holds, so a work repo can end up authenticating as your personal key, whichever one GitHub accepts first. To avoid that, each identity file pins a single key with `core.sshCommand` (`IdentitiesOnly=yes -i <pubkey>`). Public keys aren't secret, but the files do have to exist on disk. Pull them out of 1Password with `ssh-add -L`:

```bash
ssh-add -L | grep 'GitHub Personal$' > ~/.ssh/github-personal.pub
ssh-add -L | grep 'GitHub Work$' > ~/.ssh/github-work.pub
```

The first `git fetch` in a folder pops a 1Password approval (Touch ID). Approve it once and the key stays authorized for the session.

GitHub keeps auth keys and signing keys separate, so for the green Verified badge you have to add the same public key a second time, as a Signing Key (Settings > SSH and GPG keys > New SSH key, then pick Key type: Signing Key). Skip that and every commit shows up as Unverified, even though it's signed. Grab a key with:

```bash
pbcopy < ~/.ssh/github-personal.pub
```

### rtk

`rtk/config.toml` is symlinked to `~/Library/Application Support/rtk/config.toml`. It keeps `git` and `gh` commands out of rtk's rewrites, because `/ship` and `/steward` only accept them written out in full.

### Claude Code

- `CLAUDE.md` - global instructions, symlinked to `~/.claude/CLAUDE.md`
- `settings.json` - model, permissions (secrets denied, commit/push ask first), hooks, enabled plugins, marketplace sources, statusline config
- `statusline-command.sh` - status bar with the model, repo and branch, 5h and 7d rate limits, context use, session cost and the uncommitted diff size
- `hooks/` - run by `settings.json` straight from the repo, so they aren't symlinked:
  - before a tool runs: a secret scan on edits and Bash commands, a commit message check, and a block on any Bash command that names a `.env*` or `.private.zsh` file. Claude has to ask first before risky Bash commands (recursive force deletes, bulk deletes through find, xargs or parallel, a download piped into a shell, sudo, installing a package) and before an edit that adds a dependency to a manifest like `package.json` or `Brewfile`
  - after each edit: AI-tells, debug-call, skipped-test and empty-catch checks, a warning once an instruction file (`CLAUDE.md`, `SKILL.md`, rules, agents, commands) passes 200 lines, and the project's own reminders for that file (below)
  - at the end of each reply: the edited files get formatted, then checks for leftover tagged debug logs, servers Claude started and left running, and code changed with no test or build run after it. Every new comment and new test gets listed with a note on when it is worth keeping, whether it came from an edit or shows up in the git diff
  - when a session starts: lines already in the git diff are marked as seen, so your own uncommitted comments and tests aren't listed
  - after compaction: the branch, last commit and uncommitted files, restated for the model
  - when a session ends: its temp files are removed
- Project reminders: any repo can keep a `.claude/reminders` file. Each line is `<glob> [<glob>...]: <note>`, and after an edit to a matching file the note goes to Claude. This repo's own file is an example
- `skills/`, `commands/`, `rules/` - directory symlinks, so anything added here shows up in `~/.claude`

On a fresh machine, plugins listed in `settings.json` may need manual install via `claude plugins install <name>` if Claude Code doesn't auto-install them.
