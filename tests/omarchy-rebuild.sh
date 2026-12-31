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
  [[ -x "$HOME/.local/bin/borderpreview" && -L "$HOME/.local/share/applications/borderpreview.desktop" ]]
  [[ -L "$HOME/.config/quickshell/borderpreview/shell.qml" && -L "$HOME/.config/hypr/dotfiles/border.lua" ]]
  [[ ! -L "$HOME/.config/hypr/bindings.conf" && -L "$HOME/.config/hypr/looknfeel.conf" ]]
  [[ "$HOME/.config/omarchy/shell.json" -ef "$layer/omarchy/.config/omarchy/shell.json" ]]
  [[ -L "$HOME/.config/dotfiles/zen/user.js" && -L "$HOME/.config/espanso/config/default.yml.example" ]]
  jq -e '.["install.prusa-slicer"].action | contains("pacman -S --needed extra/prusa-slicer")' \
    "$HOME/.config/omarchy/extensions/omarchy-menu.jsonc" >/dev/null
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

# PrusaSlicer uses a writable local profile; never link it into Git.
(
  source "$DOTFILES_DIR/scripts/lib/prusaslicer.sh"
  export DOTFILES_PROFILE=profile-lux-omarchy HOME="$tmp/profile-lux-omarchy"
  export XDG_CONFIG_HOME="$HOME/.config"
  seed="$HOME/.config/dotfiles/prusaslicer/PrusaSlicer.ini"
  dir="$XDG_CONFIG_HOME/PrusaSlicer"
  ini="$dir/PrusaSlicer.ini"
  bundled="$tmp/bundled"
  mkdir -p "$bundled"
  touch "$bundled"/{Creality,PrusaResearch,Templates}.{ini,idx}
  prusa-slicer() { :; }
  pgrep() { return 1; }
  restore_prusaslicer_settings 1 "$bundled"
  [[ ! -e $dir ]]
  restore_prusaslicer_settings 0 "$bundled"
  cmp "$seed" "$ini"
  [[ ! -L $ini && -f $dir/vendor/Creality.ini ]]
  printf 'view_mode = simple\n[recent]\nlocal = kept\n[presets]\nphysical_printer = local\nprinter = local\n' > "$ini"
  restore_prusaslicer_settings 0 "$bundled"
  grep -qx 'view_mode = simple' "$ini"
  rm "$dir/.dotfiles-settings"
  have_tty() { return 0; }
  confirm() { return 1; }
  restore_prusaslicer_settings 0 "$bundled"
  grep -qx 'view_mode = simple' "$ini"
  confirm() { return 0; }
  restore_prusaslicer_settings 0 "$bundled"
  grep -qx 'view_mode = expert' "$ini"
  grep -qx 'printer = local' "$ini"
  grep -qx 'local = kept' "$ini"
  grep -qx 'view_mode = simple' "$HOME"/.dotfiles-backup/prusaslicer.*/PrusaSlicer.ini
)

# Border preferences belong to the local home. Never touch the running compositor.
(
  mkdir -p "$tmp/border-bin"
  printf '#!/bin/sh\necho ok\n' >"$tmp/border-bin/hyprctl"
  chmod +x "$tmp/border-bin/hyprctl"
  export PATH="$tmp/border-bin:$PATH"
  app="$HOME/.local/bin/borderpreview"
  saved="$HOME/.local/state/dotfiles/border-preview"
  "$app" --save 16 50
  "$app" --preview 8 100
  [[ $(cat "$saved") == '16 50' ]]
  if "$app" --save 24 100; then exit 1; fi
  if command -v lua >/dev/null; then
    lua - <<'LUA'
local border = dofile(os.getenv("HOME") .. "/.config/hypr/dotfiles/border.lua")
local saved = border()
assert(saved.angle == 45 and saved.colors[1] == "rgba(33ccff77)")
assert(border(0, 0) == "rgba(50fa7b00)")
assert(border(8, 100) == "rgba(f2fcffff)")
assert(#border(19, 100).colors == 5)
LUA
  fi
  "$app" --save 0 100
  [[ ! -e "$saved" ]]
)

# Exercise both peer directions without reading real peer data or invoking UFW.
(
  export HOME="$tmp/lanmouse-home" PATH="$tmp/lanmouse-bin:$PATH"
  mkdir -p "$HOME/.config/lan-mouse" "$tmp/lanmouse-bin"
  printf '#!/bin/sh\nprintf "%%s\\n" "$*" > "$HOME/request"\n' > "$tmp/lanmouse-bin/sudo"
  printf '#!/bin/sh\nexit 1\n' > "$tmp/lanmouse-bin/ufw"
  printf '%s\n' '#!/bin/sh' 'echo "$4 dev test0"' > "$tmp/lanmouse-bin/ip"
  chmod +x "$tmp/lanmouse-bin/"*
  helper="$DOTFILES_DIR/scripts/lan-mouse-peer"
  config="$HOME/.config/lan-mouse/config.toml"
  for host in nox lux; do
    export DOTFILES_PROFILE="profile-$host-omarchy"
    peer=lux
    if [[ $host == lux ]]; then peer=nox; fi
    # Substitute a synthetic LAN address in the shipped example.
    sed -e 's/^# \(\[\[clients\]\]\|"\|hostname\|position\|activate_on_startup\|ips\|port\)/\1/' \
        -e 's/^ips = .*/ips = ["192.168.254.123"]/' \
        "$DOTFILES_DIR/stow/$DOTFILES_PROFILE/lan-mouse/.config/lan-mouse/config.toml.example" > "$config"
    "$helper" "$peer" --firewall --dry-run
    [[ ! -e "$HOME/request" ]]
    if "$helper" "$peer" --firewall <<<n; then exit 1; fi
    [[ ! -e "$HOME/request" ]]
    "$helper" "$peer" --firewall <<<y
    [[ $(cat "$HOME/request") == "ufw allow in on test0 from 192.168.254.123 to any port 4242 proto udp comment Lan Mouse from ${peer^^}" ]]
    rm "$HOME/request"
    sed -i 's|192.168.254.123|0.0.0.0/0|' "$config"
    if "$helper" "$peer" --firewall --dry-run; then exit 1; fi
  done
)

# GUI discovery: no real network, credentials or firewall changes.
(
  export HOME="$tmp/lanmouse-gui"
  # shellcheck disable=SC1091
  source "$DOTFILES_DIR/stow/os-omarchy/lan-mouse/.local/libexec/lan-mouse-lan"
  rules="$HOME/user.rules"
  printf '%s\n' '-A ufw-user-input -p udp --dport 4242 -s 192.168.2.7 -j ACCEPT' > "$rules"
  peer_allowed test0 192.168.2.7
  printf '%s\n' '-A ufw-user-input -i test0 -p udp --dport 4242 -s 192.168.2.7 -j ACCEPT' > "$rules"
  peer_allowed test0 192.168.2.7
  if peer_allowed other0 192.168.2.7; then exit 1; fi
  : > "$rules"
  mkdir -p "$(dirname "$bin")" "$(dirname "$config")"
  printf '%s\n' 'clients = [{hostname="desk"}, {hostname="tablet"}]' \
    '[authorized_fingerprints]' 'fixture="DESK"' >"$config"
  cat >"$bin" <<'EOF'
#!/bin/bash
if [[ $2 == list ]]; then
  echo "id 3: desk:4242 (right) active: true, ips: {${IPS:-}}"
else
  echo "$*" >> "$HOME/log"
fi
EOF
  chmod +x "$bin"
  getent() { echo "$IP STREAM $2"; }
  ip() { echo "$4 dev test0 src 192.168.2.3"; }
  pkexec() { echo "$*" >> "$HOME/log"; }
  IP=192.168.2.7
  while read -r host trusted saved; do
    sync_peer "$host" "$trusted" "$saved"
  done < <(peers)
  grep -Fx 'cli set-ips 3 192.168.2.7' "$HOME/log"
  export IPS=$IP
  sync_peer desk 1 "$IPS"
  IP=192.168.2.8
  sync_peer desk 1 "$IPS"
  grep -Fx 'cli set-ips 3 192.168.2.8' "$HOME/log"
  if [[ -x /usr/bin/ufw ]]; then
    [[ $(grep -c 'ufw allow' "$HOME/log") == 2 ]]
    grep -F 'from 192.168.2.8 to any port 4242 proto udp comment Lan Mouse from DESK' "$HOME/log"
  fi
)

# Exercise Zen in a disposable checkout. Never write to the source snapshot.
(
  export HOME="$tmp/zen-home" XDG_CONFIG_HOME="$tmp/zen-home/.config"
  profile="$XDG_CONFIG_HOME/zen/Test Profile"
  shared="$tmp/stow/os-omarchy/zen/.config/dotfiles/zen"
  mkdir -p "$profile" "$tmp/scripts" "$shared"
  cp "$DOTFILES_DIR/scripts/zen-profile" "$tmp/scripts/"
  cp "$DOTFILES_DIR/stow/os-omarchy/zen/.config/dotfiles/zen/user.js" "$shared/"
  printf '[InstallTest]\nDefault=Test Profile\n' > "$XDG_CONFIG_HOME/zen/profiles.ini"
  printf 'user_pref("zen.view.sidebar-expanded", false);\nuser_pref("private.example", true);\n' > "$profile/prefs.js"
  printf '{"key_reload":{"key":"R","modifiers":"meta"}}\n' > "$profile/customKeys.json"
  # Match the template to the test input so save needs no interactive overwrite.
  awk '/^user_pref\("zen\.(view|tabs)\./' "$shared/user.js" >> "$profile/prefs.js"
  "$tmp/scripts/zen-profile" save
  ! grep -q 'private.example' "$shared/user.js" || exit 1
  ln -s local "$profile/lock"
  if "$tmp/scripts/zen-profile" apply; then exit 1; fi
  rm "$profile/lock"
  # A stale Mozilla link is safe only when the actual record lock is free.
  ln -s '127.0.0.1:+12345' "$profile/lock"
  touch "$profile/.parentlock"
  if flock --fcntl "$profile/.parentlock" "$tmp/scripts/zen-profile" save; then exit 1; fi
  if flock --fcntl "$profile/.parentlock" "$tmp/scripts/zen-profile" apply; then exit 1; fi
  "$tmp/scripts/zen-profile" save
  rm "$profile/customKeys.json"
  "$tmp/scripts/zen-profile" apply
  "$tmp/scripts/zen-profile" apply
  cmp "$shared/customKeys.json" "$profile/customKeys.json"
  cmp "$shared/user.js" "$profile/user.js"
)

# Simulate a refresh writing through a symlink in a disposable Git tree.
# A successful Stow plan alone would not detect this.
(
  cli="$DOTFILES_DIR/scripts/dotfiles"
  unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_PREFIX
  export DOTFILES_PROFILE=profile-lux-omarchy HOME="$tmp/check-home"
  export DOTFILES_DIR="$tmp/check-repo"
  shell="stow/$DOTFILES_PROFILE/omarchy/.config/omarchy/shell.json"
  mkdir -p "$HOME/.config/omarchy" "$DOTFILES_DIR/${shell%/*}" "$tmp/bin"
  cd "$DOTFILES_DIR"
  git init -q
  printf '%s\n' '{"bar":{"layout":{"left":[{"id":"test.menu"}]}}}' >"$shell"
  git add "$shell"
  git -c core.hooksPath=/dev/null -c user.name=Test -c user.email=test@example.invalid commit -qm baseline
  target="$HOME/.config/omarchy/shell.json"
  ln -s "$DOTFILES_DIR/$shell" "$target"
  export PATH="$tmp/bin:$PATH" HYPRLAND_INSTANCE_SIGNATURE=fixture
  cat >"$tmp/bin/hyprctl" <<'MOCK'
#!/bin/sh
echo "${MOCK_ERROR:-}"
MOCK
  cat >"$tmp/bin/omarchy" <<'MOCK'
#!/bin/sh
printf '[{"id":"test.menu","enabled":%s}]\n' "${MOCK_ENABLED:-true}"
MOCK
  chmod +x "$tmp/bin/"{hyprctl,omarchy}
  "$cli" check-omarchy
  if MOCK_ERROR='invalid Lua' "$cli" check-omarchy; then exit 1; fi
  if MOCK_ENABLED=false "$cli" check-omarchy; then exit 1; fi
  printf '%s\n' '{"bar":{"layout":{}}}' >"$target"
  if "$cli" check-omarchy; then exit 1; fi
  git restore "$shell"
  unlink "$target"
  cp "$shell" "$target"
  if "$cli" check-omarchy; then exit 1; fi
)
