#!/usr/bin/env bash
# Exercise real Stow against disposable homes without invoking any services.
set -euo pipefail
export DOTFILES_DIR
DOTFILES_DIR="$(cd "$(dirname "$0")/.." && pwd)"
export DOTFILES_OS=omarchy DOTFILES_STOW_CONFLICTS=backup
unset DOTFILES_BACKUP_DIR
# shellcheck source=scripts/lib/common.sh
source "$DOTFILES_DIR/scripts/lib/common.sh"
# shellcheck source=scripts/lib/stow.sh
source "$DOTFILES_DIR/scripts/lib/stow.sh"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
for layer in "$DOTFILES_DIR"/stow/profile-*-omarchy; do
  export DOTFILES_PROFILE="${layer##*/}"
  export HOME="$tmp/$DOTFILES_PROFILE"
  mkdir -p "$HOME/.config/omarchy" "$HOME/.config/hypr"
  printf '{"version":1}\n' >"$HOME/.config/omarchy/shell.json"
  for file in bindings autostart looknfeel monitors; do
    printf '%s\n' '-- local' >"$HOME/.config/hypr/$file.lua"
  done
  ln -s "$DOTFILES_DIR/stow/os-omarchy/hyprland/.config/hypr/bindings.conf" "$HOME/.config/hypr/bindings.conf"
  ln -s "$HOME/unrelated" "$HOME/.config/hypr/looknfeel.conf"
  apply_all_layers --restow
  [[ ! -L "$HOME/.config/hypr/bindings.conf" && -L "$HOME/.config/hypr/looknfeel.conf" ]]
  [[ "$HOME/.config/omarchy/shell.json" -ef "$layer/omarchy/.config/omarchy/shell.json" ]]
  [[ -L "$HOME/.config/dotfiles/zen/user.js" && -L "$HOME/.config/espanso/config/default.yml.example" ]]
  [[ ! -L "$HOME/.config/espanso" && ! -e "$HOME/.config/espanso/match/base.yml" ]]
  roots=("$HOME"/.dotfiles-backup/*)
  [[ ${#roots[@]} == 1 && "$(cat "${roots[0]}/.config/omarchy/shell.json")" == '{"version":1}' ]]
  if [[ "$DOTFILES_PROFILE" == profile-nox-omarchy ]]; then
    [[ ! -L "$HOME/.config/hypr/bindings.lua" ]]
  else
    [[ -L "$HOME/.config/hypr/bindings.lua" ]]
  fi
  DOTFILES_STOW_CONFLICTS=skip apply_all_layers --restow
  echo "ok $DOTFILES_PROFILE clean on repeat"
done
