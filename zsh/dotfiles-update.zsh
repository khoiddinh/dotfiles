# Dotfiles update check, sourced from zshrc.
#
# Fetches this repo in the background (at most once per
# DOTFILES_FETCH_HOURS), and when upstream has new commits, lists them and
# asks whether to pull and update. Nothing is pulled without a "y", unless
# DOTFILES_AUTO_PULL=1 (set it in ~/.zsh_custom, which is not committed).
#
# Settings (put them in ~/.zsh_custom):
#   DOTFILES_UPDATE_CHECK=0   turn the check off
#   DOTFILES_AUTO_PULL=1      pull and update without asking
#   DOTFILES_FETCH_HOURS=24   how often to fetch in the background

() {
  [[ -o interactive ]] || return 0
  [[ "${DOTFILES_UPDATE_CHECK:-1}" == 0 ]] && return 0

  # This file lives in <repo>/zsh/; resolve symlinks to find the repo.
  local dir=${${(%):-%x}:A:h:h}
  [[ -d "$dir/.git" ]] || return 0
  command -v git >/dev/null 2>&1 || return 0

  # Only track main; stay out of the way on other branches.
  [[ "$(git -C "$dir" symbolic-ref --short -q HEAD)" == main ]] || return 0

  local upstream
  upstream=$(git -C "$dir" rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null) || return 0

  local state="${XDG_CACHE_HOME:-$HOME/.cache}/dotfiles"
  mkdir -p "$state"

  # Background fetch, throttled. BatchMode/TERMINAL_PROMPT keep it from ever
  # asking for a password; if auth fails it just fails quietly.
  zmodload zsh/datetime
  local last=0
  [[ -r "$state/last-fetch" ]] && last=$(<"$state/last-fetch")
  if (( EPOCHSECONDS - last > ${DOTFILES_FETCH_HOURS:-24} * 3600 )); then
    print -r -- "$EPOCHSECONDS" >| "$state/last-fetch"
    (
      GIT_TERMINAL_PROMPT=0 GIT_SSH_COMMAND="ssh -o BatchMode=yes" \
        git -C "$dir" fetch --quiet
    ) >/dev/null 2>&1 &!
  fi

  # Compare against what the last fetch saw (purely local, so it's fast).
  local behind ahead remote_sha
  behind=$(git -C "$dir" rev-list --count 'HEAD..@{u}' 2>/dev/null) || return 0
  (( behind > 0 )) || return 0
  ahead=$(git -C "$dir" rev-list --count '@{u}..HEAD' 2>/dev/null)
  remote_sha=$(git -C "$dir" rev-parse '@{u}')

  # Already answered "no" to these exact commits: stay quiet until newer ones land.
  [[ -r "$state/declined" && "$(<"$state/declined")" == "$remote_sha" ]] && return 0

  local s=""; (( behind > 1 )) && s="s"
  print -P "\n%F{blue}dotfiles:%f $behind new commit$s on $upstream"
  git -C "$dir" log --oneline --no-decorate -n 10 'HEAD..@{u}' | sed 's/^/  /'
  (( behind > 10 )) && print "  ..."

  if (( ahead > 0 )) || [[ -n "$(git -C "$dir" status --porcelain --untracked-files=no)" ]]; then
    print "Your copy in $dir has local changes, so it won't be pulled automatically."
    print "Commit or stash them, then run: $dir/update.sh --pull"
    print -r -- "$remote_sha" >| "$state/declined"
    return 0
  fi

  if [[ "${DOTFILES_AUTO_PULL:-0}" == 1 ]]; then
    "$dir/update.sh" --pull --yes
    return 0
  fi

  if read -q "?Pull and update now? [y/N] "; then
    print
    "$dir/update.sh" --pull --yes
  else
    print "\nSkipped. Run $dir/update.sh --pull any time."
    print -r -- "$remote_sha" >| "$state/declined"
  fi
}
