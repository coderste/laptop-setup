#!/bin/bash

set -euo pipefail

readonly repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
readonly iterm_domain="com.googlecode.iterm2"

backup_file() {
    local source="$1" destination="$2"

    if [[ -f "$source" ]]; then
        cp "$source" "$destination"
        printf 'Copied %s\n' "$source"
    else
        printf 'Skipped %s (missing)\n' "$source"
    fi
}

backup_iterm() (
    local staging
    staging="$(mktemp -d "${TMPDIR:-/tmp}/laptop-setup-iterm.XXXXXX")"
    trap 'rm -rf "$staging"' EXIT

    if /usr/bin/defaults export "$iterm_domain" "$staging/current.plist"; then
        python3 "$repo_dir/iterm/preferences.py" capture "$staging/current.plist" "$staging/portable.plist"
        /usr/bin/plutil -lint "$staging/portable.plist"
        cp "$staging/portable.plist" "$repo_dir/iterm/$iterm_domain.plist"
        printf 'Exported iTerm2 preferences\n'
    else
        printf 'Skipped iTerm2 preferences (no preferences available)\n'
    fi
)

for file in .zprofile .zshrc .gitconfig .gitconfig-personal .gitignore .aliases; do
    backup_file "$HOME/$file" "$repo_dir/config/$file"
done
backup_file "$HOME/.aws/config" "$repo_dir/config/.aws"

if [[ -d "$HOME/.git-hooks" ]]; then
    cp -R "$HOME/.git-hooks/." "$repo_dir/.git-hooks/"
fi

backup_iterm
printf 'Review the changes with git status and git diff.\n'
