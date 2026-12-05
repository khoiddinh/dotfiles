#!/usr/bin/env bash
# Update everything install.sh installed: Homebrew packages, Oh My Zsh,
# zsh plugins, and Neovim (NvChad) plugins. Safe to run any time.
set -euo pipefail

log() { printf "\n==> %s\n" "$1"; }

if [ -x /opt/homebrew/bin/brew ]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

if command -v brew >/dev/null 2>&1; then
  log "Updating Homebrew packages"
  brew update
  brew upgrade
  brew cleanup
fi

ZSH="${ZSH:-$HOME/.oh-my-zsh}"
if [ -f "$ZSH/tools/upgrade.sh" ]; then
  log "Updating Oh My Zsh"
  ZSH="$ZSH" zsh -f "$ZSH/tools/upgrade.sh" || true
fi

for dir in "$ZSH"/custom/plugins/*/; do
  if [ -d "$dir/.git" ]; then
    log "Updating zsh plugin: $(basename "$dir")"
    git -C "$dir" pull --ff-only
  fi
done

if command -v nvim >/dev/null 2>&1 && [ -e "$HOME/.config/nvim" ]; then
  log "Updating Neovim plugins (NvChad)"
  nvim --headless "+Lazy! sync" +qa
fi

log "Done. Restart your terminal."
