#!/bin/bash

set -euo pipefail

readonly repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
readonly nvim_repo="https://github.com/coderste/neovim-config.git"
readonly iterm_domain="com.googlecode.iterm2"
backup_dir=""

log() {
    printf '%s\n' "$*"
}

ensure_backup_dir() {
    if [[ -z "$backup_dir" ]]; then
        backup_dir="$(mktemp -d "$HOME/.laptop-setup-backup.XXXXXX")"
        log "Saving previous settings in $backup_dir"
    fi
}

install_homebrew() {
    local brew_bin installer shellenv

    if command -v brew >/dev/null 2>&1; then
        brew_bin="$(command -v brew)"
    else
        brew_bin=/opt/homebrew/bin/brew
        if [[ "$(uname -m)" == x86_64 ]]; then
            brew_bin=/usr/local/bin/brew
        fi
        if [[ ! -x "$brew_bin" ]]; then
            log "Installing Homebrew"
            installer="$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
            /bin/bash -c "$installer"
        fi
    fi

    shellenv="$("$brew_bin" shellenv bash)"
    eval "$shellenv"
}

setup_zsh() {
    local plugins_dir="$HOME/.oh-my-zsh/custom/plugins"
    local plugin source target

    if [[ ! -f "$HOME/.oh-my-zsh/oh-my-zsh.sh" ]]; then
        git clone --depth 1 https://github.com/ohmyzsh/ohmyzsh.git "$HOME/.oh-my-zsh"
    fi

    mkdir -p "$plugins_dir"
    for plugin in zsh-autosuggestions zsh-syntax-highlighting; do
        source="$repo_dir/oh-my-zsh/plugins/$plugin"
        target="$plugins_dir/$plugin"
        if [[ ! -e "$target" ]]; then
            ln -sfn "$source" "$target"
        fi
    done

    local file destination
    for file in .zprofile .zshrc; do
        destination="$HOME/$file"
        if cmp -s "$repo_dir/config/$file" "$destination"; then
            continue
        fi
        if [[ -e "$destination" || -L "$destination" ]]; then
            ensure_backup_dir
            mv "$destination" "$backup_dir/"
        fi
        cp "$repo_dir/config/$file" "$destination"
    done
}

setup_neovim() (
    local config_root="${XDG_CONFIG_HOME:-$HOME/.config}"
    local destination="$config_root/nvim"
    local origin staging previous

    if [[ -e "$destination/.git" && -f "$destination/init.lua" ]]; then
        origin="$(git -C "$destination" config --local --get remote.origin.url || true)"
        case "${origin%.git}" in
            https://github.com/coderste/neovim-config|git@github.com:coderste/neovim-config|ssh://git@github.com/coderste/neovim-config|git@github-personal:coderste/neovim-config)
                log "Using the existing Neovim checkout at $destination"
                return
                ;;
        esac
    fi

    mkdir -p "$config_root"
    staging="$(mktemp -d "$config_root/.nvim-setup.XXXXXX")"
    trap 'rm -rf "$staging"' EXIT
    git clone "$nvim_repo" "$staging/nvim"
    if [[ ! -f "$staging/nvim/init.lua" ]]; then
        log "The Neovim checkout is missing init.lua" >&2
        return 1
    fi

    previous=""
    if [[ -e "$destination" || -L "$destination" ]]; then
        ensure_backup_dir
        previous="$backup_dir/nvim"
        mv "$destination" "$previous"
    fi
    if ! mv "$staging/nvim" "$destination"; then
        if [[ -n "$previous" ]]; then
            mv "$previous" "$destination"
        fi
        return 1
    fi
    log "Installed Neovim configuration at $destination"
)

seed_config() {
    local file hook target

    for file in .gitconfig .gitconfig-personal .gitignore .aliases; do
        if [[ ! -e "$HOME/$file" && ! -L "$HOME/$file" ]]; then
            cp "$repo_dir/config/$file" "$HOME/$file"
        fi
    done

    mkdir -p "$HOME/.aws" "$HOME/.git-hooks" "$HOME/code/personal" "$HOME/code/work"
    if [[ ! -e "$HOME/.aws/config" && ! -L "$HOME/.aws/config" ]]; then
        cp "$repo_dir/config/.aws" "$HOME/.aws/config"
    fi
    for hook in "$repo_dir/.git-hooks/"*; do
        target="$HOME/.git-hooks/${hook##*/}"
        if [[ ! -e "$target" && ! -L "$target" ]]; then
            cp -R "$hook" "$target"
        fi
    done
}

setup_docker_compose() {
    local plugin_dir="${DOCKER_CONFIG:-$HOME/.docker}/cli-plugins"
    local plugin="$HOMEBREW_PREFIX/lib/docker/cli-plugins/docker-compose"

    if [[ -x "$plugin" && ! -e "$plugin_dir/docker-compose" && ! -L "$plugin_dir/docker-compose" ]] &&
        ! docker compose version >/dev/null 2>&1; then
        mkdir -p "$plugin_dir"
        ln -s "$plugin" "$plugin_dir/docker-compose"
    fi
}

setup_iterm() (
    local mode="${1:-}" status=0 staging had_preferences=false
    pgrep -x 'iTerm2|iTerm' >/dev/null || status=$?
    if [[ "$status" == 0 ]]; then
        log "Quit iTerm2 and run ./setup.sh --iterm-only from Terminal.app to apply its settings." >&2
        [[ "$mode" != --iterm-only ]]
        return
    elif [[ "$status" != 1 ]]; then
        log "Could not check whether iTerm2 is running." >&2
        return 1
    fi

    staging="$(mktemp -d "${TMPDIR:-/tmp}/laptop-setup-iterm.XXXXXX")"
    trap 'rm -rf "$staging"' EXIT
    if /usr/bin/defaults read "$iterm_domain" >/dev/null 2>&1; then
        /usr/bin/defaults export "$iterm_domain" "$staging/current.plist"
        had_preferences=true
    else
        /usr/bin/plutil -create xml1 "$staging/current.plist"
    fi
    python3 "$repo_dir/iterm/preferences.py" merge "$staging/current.plist" \
        "$staging/merged.plist" "$repo_dir/iterm/$iterm_domain.plist"

    if [[ -f "$staging/merged.plist" ]]; then
        if [[ "$had_preferences" == true ]]; then
            ensure_backup_dir
            cp "$staging/current.plist" "$backup_dir/$iterm_domain.plist"
        fi
        /usr/bin/defaults import "$iterm_domain" "$staging/merged.plist"
        log "Applied iTerm2 settings"
    else
        log "iTerm2 settings are already up to date"
    fi
)

main() {
    if [[ "$OSTYPE" != darwin* ]]; then
        log "This setup script requires macOS." >&2
        return 1
    fi

    case "${1:-}" in
        --iterm-only)
            setup_iterm --iterm-only
            return
            ;;
        "")
            ;;
        *)
            log "Usage: $0 [--iterm-only]" >&2
            return 2
            ;;
    esac

    log "Installing Homebrew packages"
    install_homebrew
    brew bundle install --no-upgrade --file="$repo_dir/Brewfile"
    setup_docker_compose

    log "Setting up zsh"
    git -C "$repo_dir" submodule update --init --recursive
    setup_zsh
    seed_config
    setup_neovim

    setup_iterm

    if [[ -t 0 && -t 1 ]] && ! gh auth status >/dev/null 2>&1; then
        gh auth login
    fi

    log "Open a new login shell to load your settings. Start nvim to install its plugins and language servers."
}

main "$@"
