#!/usr/bin/env bash
# Update everything install.sh installed: Homebrew packages, Oh My Zsh,
# zsh plugins, and Neovim (NvChad) plugins. Safe to run any time.
#
#   ./update.sh               update the tools only
#   ./update.sh --pull        pull new commits to this repo first (shows them
#                             and asks), re-run install.sh, then update the tools
#   ./update.sh --pull --yes  same, without asking
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

log() { printf "\n==> %s\n" "$1"; }

usage() {
  sed -n '2,8p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

# Fast-forward this repo to its upstream. Refuses on local changes or a
# diverged branch rather than merging. Sets PULLED=1 if it pulled.
pull_repo() {
  local yes="$1"
  local branch
  branch=$(git -C "$DOTFILES_DIR" symbolic-ref --short -q HEAD || true)
  if [ "$branch" != main ]; then
    log "On branch '${branch:-detached}', not main; skipping pull"
    return 0
  fi

  local upstream
  if ! upstream=$(git -C "$DOTFILES_DIR" rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null); then
    log "This branch has no upstream; skipping pull"
    return 0
  fi

  if [ -n "$(git -C "$DOTFILES_DIR" status --porcelain --untracked-files=no)" ]; then
    echo "You have local changes in $DOTFILES_DIR. Commit or stash them, then try again." >&2
    exit 1
  fi

  log "Fetching $upstream"
  git -C "$DOTFILES_DIR" fetch --quiet

  local behind
  behind=$(git -C "$DOTFILES_DIR" rev-list --count 'HEAD..@{u}')
  if [ "$behind" -eq 0 ]; then
    log "Dotfiles already up to date"
    return 0
  fi

  log "Incoming commits:"
  git -C "$DOTFILES_DIR" log --oneline --no-decorate 'HEAD..@{u}' | sed 's/^/  /'

  if [ "$yes" -eq 0 ]; then
    local reply
    read -r -p "Apply these? [y/N] " reply
    case "$reply" in
      y|Y|yes) ;;
      *) echo "Not pulled."; return 0 ;;
    esac
  fi

  if ! git -C "$DOTFILES_DIR" merge --ff-only --quiet '@{u}'; then
    echo "Your branch has diverged from $upstream; rebase or merge it yourself." >&2
    exit 1
  fi

  # New configs may need linking and new Brewfile entries installing.
  # Without --git, install.sh leaves ~/.gitconfig alone.
  log "Re-running install.sh"
  "$DOTFILES_DIR/install.sh"
  PULLED=1
}

update_tools() {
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
}

main() {
  local pull=0 yes=0
  while [ $# -gt 0 ]; do
    case "$1" in
      --pull) pull=1 ;;
      -y|--yes) yes=1 ;;
      -h|--help) usage; exit 0 ;;
      *) echo "Unknown arg: $1" >&2; usage >&2; exit 2 ;;
    esac
    shift
  done

  PULLED=0
  if [ "$pull" -eq 1 ]; then
    pull_repo "$yes"
  fi
  if [ "$PULLED" -eq 1 ]; then
    # The pull may have changed this script: finish with the new copy.
    exec "$DOTFILES_DIR/update.sh"
  fi

  update_tools
}

# Everything runs inside main, so bash has read the whole script before a
# pull can rewrite it.
main "$@"; exit
