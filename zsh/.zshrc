# homebrew
eval "$(/opt/homebrew/bin/brew shellenv)"

# fnm: switches node on cd when a folder has .nvmrc or .node-version
eval "$(fnm env --use-on-cd --shell zsh)"

# user binaries
export PATH="$HOME/.local/bin:$PATH"

# 1Password SSH agent
export SSH_AUTH_SOCK="$HOME/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"

# zinit
ZINIT_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}/zinit/zinit.git"

if [ ! -d "$ZINIT_HOME" ]; then
    mkdir -p "$(dirname $ZINIT_HOME)"
    git clone https://github.com/zdharma-continuum/zinit.git "$ZINIT_HOME"
fi

source "${ZINIT_HOME}/zinit.zsh"

# zsh plugins
zinit light zsh-users/zsh-completions
zinit light zsh-users/zsh-autosuggestions
zinit light Aloxaf/fzf-tab
zinit light junegunn/fzf-git.sh
zinit light MichaelAquilina/zsh-you-should-use
# highlighting wraps every widget, so it goes after the other plugins
zinit light zdharma-continuum/fast-syntax-highlighting
# must load after highlighting
zinit light zsh-users/zsh-history-substring-search
bindkey '^[[A' history-substring-search-up
bindkey '^[[B' history-substring-search-down

# snippets
zinit snippet OMZL::git.zsh
zinit snippet OMZP::git
zinit snippet OMZP::gh
zinit snippet OMZP::npm
zinit snippet OMZP::brew
zinit snippet OMZP::command-not-found

# load completions
autoload -Uz compinit && compinit

zinit cdreplay -q

# history
HISTSIZE=5000
HISTFILE=~/.zsh_history
SAVEHIST=$HISTSIZE
setopt appendhistory
setopt sharehistory
setopt hist_ignore_space
setopt hist_ignore_all_dups
setopt hist_save_no_dups
setopt hist_ignore_dups
setopt hist_find_no_dups

# completion styling
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' menu no
# zsh no longer has the command name in the style's context here, so check the typed words
zstyle -e ':completion:*:warnings' format '[[ $words[1] == cd ]] && reply=("%F{yellow}no matching folders%f")'
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'ls --color $realpath'
zstyle ':fzf-tab:complete:__zoxide_z:*' fzf-preview 'ls --color $realpath'
zstyle ':fzf-tab:complete:(cd|__zoxide_z):*' fzf-min-height 15

# aliases
alias o="open"
alias oo="open ."
alias ls='ls --color'
alias c='clear'

# functions
() {
	local file
	for file in "$HOME"/.dotfiles/zsh/functions/*.zsh(N); do
		source "$file"
	done
}

# private
[ -f $HOME/.dotfiles/zsh/.private.zsh ] && source $HOME/.dotfiles/zsh/.private.zsh

# shell integrations
eval "$(starship init zsh)"
export FZF_CTRL_T_OPTS="
  --preview 'if [ -d {} ]; then ls --color=always -- {}; else bat --color=always --style=numbers --line-range=:200 -- {}; fi'
  --preview2 'git log --oneline --color=always -- {} 2>/dev/null'
  --preview2-window 30%
"
export FZF_ALT_C_OPTS="--preview 'ls --color=always -- {}'"
eval "$(fzf --zsh)"
if [[ $- == *i* ]]; then
    eval "$(zoxide init --cmd cd zsh)"
fi
