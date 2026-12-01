# Prevent duplicate PATH entries
typeset -U path PATH

# Homebrew
if [[ -x /opt/homebrew/bin/brew ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -x /usr/local/bin/brew ]]; then
    eval "$(/usr/local/bin/brew shellenv)"
fi

# Bun
export BUN_INSTALL="$HOME/.bun"

# CLI paths (in priority order)
path=(
    "$HOME/.local/bin"
    "$HOME/.npm-global/bin"
    "${CARGO_HOME:-$HOME/.cargo}/bin"
    "$BUN_INSTALL/bin"
    "$HOME/.composer/vendor/bin"
    "$HOME/.antigravity/antigravity/bin"
    $path
    "$HOME/.docker/bin"
)

# Homebrew Perl
if [[ -n "$HOMEBREW_PREFIX" && -d "$HOMEBREW_PREFIX/opt/perl/bin" ]]; then
    path=("$HOMEBREW_PREFIX/opt/perl/bin" $path)
fi

# 1Password SSH agent
export SSH_AUTH_SOCK="$HOME/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"
