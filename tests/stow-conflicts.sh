#!/usr/bin/env bash
set -euo pipefail
repo="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
export DOTFILES_DIR="$tmp/repo" HOME="$tmp/home" DOTFILES_OS=omarchy
export DOTFILES_PROFILE=profile-test-omarchy
unset DOTFILES_BACKUP_DIR DOTFILES_STOW_CONFLICTS
mkdir -p "$HOME" "$DOTFILES_DIR/stow/global/bash" "$DOTFILES_DIR/stow/os-omarchy/desktop"
ln -s "$repo/scripts" "$DOTFILES_DIR/scripts"
printf 'repo\n' >"$DOTFILES_DIR/stow/global/bash/.one"
printf 'repo\n' >"$DOTFILES_DIR/stow/os-omarchy/desktop/.two"
printf 'original\n' >"$HOME/.one"
printf 'original\n' >"$HOME/.two"

# Use a pseudo-terminal for the same /dev/tty path as curl | bash.
export DOTFILES_BOOTSTRAP_SOURCE_ONLY=1
if [[ "$(uname)" == Linux ]] && command -v script >/dev/null; then
  for option in 1 2 3; do
    # shellcheck disable=SC2016 # Expand in the child shell after the prompt.
    choice="$(printf '%s\n' "$option" | SHELL=/bin/bash script -qec 'source "$DOTFILES_DIR/scripts/bootstrap.sh"; choose_omarchy_conflicts; echo policy=$DOTFILES_STOW_CONFLICTS' /dev/null)"
    case "$option" in
      1) [[ "$choice" == *policy=backup* ]] ;;
      2) [[ "$choice" == *policy=ask* ]] ;;
      3) [[ "$choice" == *policy=skip* ]] ;;
    esac
  done
fi

# shellcheck source=scripts/lib/common.sh
source "$repo/scripts/lib/common.sh"
# shellcheck source=scripts/lib/stow.sh
source "$repo/scripts/lib/stow.sh"
have_tty() { return 1; }
if apply_all_layers --restow 2>/dev/null; then exit 1; fi
[[ ! -L "$HOME/.one" && ! -L "$HOME/.two" ]]
if [[ "$(uname)" == Linux ]] && command -v script >/dev/null; then
  # The second answer would skip a package if "all" failed to persist.
  # shellcheck disable=SC2016
  printf '4\n2\n' | SHELL=/bin/bash script -qec 'source "$DOTFILES_DIR/scripts/lib/common.sh"; source "$DOTFILES_DIR/scripts/lib/stow.sh"; apply_all_layers --restow' /dev/null
else
  DOTFILES_STOW_CONFLICTS=backup apply_all_layers --restow
fi
[[ -L "$HOME/.one" && -L "$HOME/.two" ]]
roots=("$HOME"/.dotfiles-backup/*)
[[ ${#roots[@]} == 1 && -z "${stow_policy:-}" ]]
for name in .one .two; do
  [[ "$(cat "${roots[0]}/$name")" == original ]]
done
if stow_backup_conflicts "${roots[0]}" "$HOME/.one" 2>/dev/null; then exit 1; fi
[[ -L "$HOME/.one" ]]
echo 'ok stow conflict choices and backup preservation'
