# Prevent duplicate PATH and completion entries
typeset -U path PATH fpath

# Node version manager
if command -v fnm >/dev/null 2>&1; then
    eval "$(fnm env --use-on-cd --shell zsh)"
fi

# Prioritise shared CLI tools
path=(
    "$HOME/.npm-global/bin"
    "$HOME/.local/bin"
    $path
)

# Oh My Zsh
export ZSH="$HOME/.oh-my-zsh"

ZSH_THEME="apple"
DISABLE_AUTO_TITLE="true"

# History
HIST_STAMPS="yyyy-mm-dd"
HISTSIZE=10000
SAVEHIST=10000

# Plugins
plugins=(
    git
    zsh-autosuggestions
    zsh-syntax-highlighting
)

# Docker completions
fpath=("$HOME/.docker/completions" $fpath)

[[ -r "$ZSH/oh-my-zsh.sh" ]] && source "$ZSH/oh-my-zsh.sh"

# Terminal title
case $TERM in
    xterm*|screen*|tmux*)
        precmd() {
            print -Pn "\e]0;%~\a"
        }
        ;;
esac

# Personal aliases/functions
[[ -f "$HOME/.aliases" ]] && source "$HOME/.aliases"

# Editor
alias vim='nvim'
alias vi='nvim'
alias vs='code .'

# Bun completions
[[ -s "$HOME/.bun/_bun" ]] && source "$HOME/.bun/_bun"

# zoxide
if command -v zoxide >/dev/null 2>&1; then
    eval "$(zoxide init zsh)"
fi

# fzf
if command -v fzf >/dev/null 2>&1; then
    source <(fzf --zsh)
fi
