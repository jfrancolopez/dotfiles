#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
failed=0
warned=0

package_items() {
  sed -e 's/#.*//' -e 's/[[:space:]]*$//' "$@" | awk 'NF'
}

known_aur_package() {
  case "$1" in
    displaylink|evdi-dkms|espanso-wayland) return 0 ;;
    *) return 1 ;;
  esac
}

allowed_source_aur_package() {
  case "$1" in
    # Dell D6000: displaylink repackages the vendor binary; EVDI must
    # build against the running Omarchy kernel (no matching binary).
    displaylink|evdi-dkms) return 0 ;;
    # The prebuilt espanso-wayland-bin Debian binary repeatedly segfaults in
    # Arch's wxGTK at startup. Build the native Wayland package against system
    # libraries until a compatible maintained binary is available.
    espanso-wayland) return 0 ;;
    *) return 1 ;;
  esac
}

known_pacman_package() {
  case "$1" in
    git|stow|tmux|fzf|fd|ripgrep|jq|bat|eza|fastfetch|btop|htop|ncdu|git-delta|direnv|tldr|neovim|zsh|curl|bash|wget|nano|ca-certificates|shellcheck|atuin|networkmanager|tailscale|pamixer|power-profiles-daemon|hypridle|iw|ghostty|alacritty|vivaldi|firefox|brave-bin|zoxide|yazi|socat|restic|age|obsidian|kdeconnect|wl-clipboard|libnotify|ollama|ollama-cuda|pacman|base-devel) return 0 ;;
    *) return 1 ;;
  esac
}

check_profile() {
  local profile="$1"
  if [[ -d "$repo_dir/stow/$profile" ]]; then
    printf 'ok profile dir: %s\n' "$profile"
  else
    printf 'missing profile dir: %s\n' "$profile" >&2
    failed=1
  fi
  if [[ -f "$repo_dir/packages/$profile/pacman.txt" && -f "$repo_dir/packages/$profile/aur.txt" ]]; then
    printf 'ok package declarations: %s/{pacman,aur}.txt\n' "$profile"
  else
    printf 'missing package declarations: %s/{pacman,aur}.txt\n' "$profile" >&2
    failed=1
  fi
}

check_forbidden_aur_packages() {
  local pkg f
  for f in "$repo_dir"/packages/*/aur.txt; do
    [[ -f "$f" ]] || continue
    while read -r pkg; do
      if [[ "$pkg" == *-git ]] && ! allowed_source_aur_package "$pkg"; then
        printf 'fail: forbidden source AUR package declaration\nfile: %s\npackage: %s\nfix: prefer official repos, then maintained *-bin packages; source builds require explicit override\n' "${f#"$repo_dir/"}" "$pkg" >&2
        failed=1
      elif [[ "$pkg" != *-bin ]] && ! allowed_source_aur_package "$pkg"; then
        printf 'fail: non-binary AUR package declaration\nfile: %s\npackage: %s\nfix: prefer official repos or a maintained *-bin package unless explicitly overridden\n' "${f#"$repo_dir/"}" "$pkg" >&2
        failed=1
      fi
      if known_aur_package "$pkg"; then
        continue
      elif known_pacman_package "$pkg"; then
        printf 'fail: forbidden AUR package declaration\nfile: %s\npackage: %s\nfix: move to the matching pacman.txt\n' "${f#"$repo_dir/"}" "$pkg" >&2
        failed=1
      fi
      if command -v pacman >/dev/null 2>&1 && pacman -Si "$pkg" >/dev/null 2>&1; then
        printf 'fail: forbidden AUR package declaration\nfile: %s\npackage: %s\nfix: move to the matching pacman.txt; package exists in official repos\n' "${f#"$repo_dir/"}" "$pkg" >&2
        failed=1
      fi
    done < <(package_items "$f")
  done
}

check_package_duplicates() {
  local kind pkg f tmp status
  for kind in pacman aur apt; do
    tmp="$(mktemp)"
    for f in "$repo_dir"/packages/*/"$kind".txt; do
      [[ -f "$f" ]] || continue
      while read -r pkg; do
        printf '%s\t%s\n' "$pkg" "${f#"$repo_dir/"}" >>"$tmp"
      done < <(package_items "$f")
    done
    status=0
    awk -F '\t' -v kind="$kind" '
      seen[$1] { printf "warn: duplicate %s package: %s in %s and %s; install helpers dedupe it\n", kind, $1, seen[$1], $2 > "/dev/stderr"; warned=1; next }
      { seen[$1]=$2 }
      END { exit warned ? 2 : 0 }
    ' "$tmp" || status=$?
    if [[ $status -eq 2 ]]; then
      warned=1
    elif [[ $status -ne 0 ]]; then
      failed=1
    fi
    rm -f "$tmp"
  done
}

check_pacman_aur_overlap_for_profile() {
  local profile="$1" pkg f pacman_tmp aur_tmp layer
  pacman_tmp="$(mktemp)"
  aur_tmp="$(mktemp)"
  for layer in global os-omarchy "$profile"; do
    f="$repo_dir/packages/$layer/pacman.txt"
    [[ -f "$f" ]] && package_items "$f" >>"$pacman_tmp"
  done
  for layer in global os-omarchy "$profile"; do
    f="$repo_dir/packages/$layer/aur.txt"
    [[ -f "$f" ]] && package_items "$f" >>"$aur_tmp"
  done
  while read -r pkg; do
    printf 'fail: package declaration overlap\nprofile: %s\npackage: %s\nfix: declare the package in pacman.txt or aur.txt, not both\n' "$profile" "$pkg" >&2
    failed=1
  done < <(sort -u "$pacman_tmp" | comm -12 - <(sort -u "$aur_tmp"))
  rm -f "$pacman_tmp" "$aur_tmp"
}

check_pacman_aur_overlap() {
  check_pacman_aur_overlap_for_profile profile-nox-omarchy
  check_pacman_aur_overlap_for_profile profile-fornax-omarchy
  check_pacman_aur_overlap_for_profile profile-lux-omarchy
}

check_pacman_declarations() {
  local pkg f
  for f in "$repo_dir"/packages/*/pacman.txt; do
    [[ -f "$f" ]] || continue
    while read -r pkg; do
      if known_aur_package "$pkg"; then
        printf 'fail: known AUR package declared as pacman\nfile: %s\npackage: %s\nfix: move it to the matching aur.txt\n' "${f#"$repo_dir/"}" "$pkg" >&2
        failed=1
      elif command -v pacman >/dev/null 2>&1 && ! pacman -Si "$pkg" >/dev/null 2>&1; then
        printf 'bad pacman declaration: %s in %s not found in official repos\n' "$pkg" "${f#"$repo_dir/"}" >&2
        failed=1
      fi
    done < <(package_items "$f")
  done
}

check_bootstrap_prereqs_declared() {
  local prereq found
  for prereq in git stow zsh curl bash ca-certificates; do
    found=0
    if package_items "$repo_dir/packages/global/pacman.txt" "$repo_dir/packages/os-omarchy/pacman.txt" | grep -qx "$prereq"; then
      found=1
    fi
    if [[ $found -eq 1 ]]; then
      printf 'ok bootstrap pacman prerequisite declared: %s\n' "$prereq"
    else
      printf 'missing bootstrap pacman prerequisite declaration: %s\n' "$prereq" >&2
      failed=1
    fi
  done
}

check_hypridle_timeouts() {
  local profile="$1" expected="$2" hypridle_conf timeouts
  hypridle_conf="$repo_dir/stow/$profile/hypridle/.config/hypr/hypridle.conf"
  if [[ ! -f "$hypridle_conf" ]]; then
    printf 'missing profile hypridle: %s\n' "$profile" >&2
    failed=1
    return
  fi

  timeouts="$(grep -E '^[[:space:]]*timeout = ' "$hypridle_conf" | tr -s ' ' | cut -d' ' -f4 | paste -sd, -)"
  if [[ "$timeouts" == "$expected" ]]; then
    printf 'ok profile hypridle timeouts: %s (%s)\n' "$profile" "$timeouts"
  else
    printf 'bad profile hypridle timeouts: %s got %s expected %s\n' "$profile" "$timeouts" "$expected" >&2
    failed=1
  fi
}

check_profile profile-nox-omarchy
check_profile profile-fornax-omarchy
check_profile profile-lux-omarchy

lux_hypr="$repo_dir/stow/profile-lux-omarchy/hyprland/.config/hypr"
if grep -Fxq 'local omarchy_monitor_scale = 2' "$lux_hypr/monitors.lua" &&
  grep -Eq 'output = "eDP-1".*scale = omarchy_monitor_scale' "$lux_hypr/monitors.lua" &&
  grep -Eq 'output = "".*scale = "auto"' "$lux_hypr/monitors.lua" &&
  grep -Fq 'name = "microsoft-surface-type-cover-keyboard"' "$lux_hypr/profile.lua" &&
  grep -Fq 'altwin:swap_alt_win' "$lux_hypr/profile.lua" &&
  grep -Fq 'hostname = "nox"' "$repo_dir/stow/profile-lux-omarchy/lan-mouse/.config/lan-mouse/config.toml.example" &&
  grep -Fq 'name = "microsoft-surface-type-cover-touchpad"' "$lux_hypr/profile.lua"; then
  printf 'ok lux Surface display and Type Cover\n'
else
  printf 'bad lux Surface display or Type Cover configuration\n' >&2
  failed=1
fi

nox_monitor="$repo_dir/stow/profile-nox-omarchy/hyprland/.config/hypr/monitors.lua"
if grep -q '^local omarchy_monitor_scale = 1$' "$nox_monitor" &&
  grep -q '^hl.monitor({ output = "", mode = "preferred", position = "auto", scale = omarchy_monitor_scale })$' "$nox_monitor"; then
  printf 'ok nox monitor scale is Display-panel persistent\n'
else
  printf 'bad nox monitor scale in %s\n' "$nox_monitor" >&2
  failed=1
fi

for profile in profile-nox-omarchy profile-fornax-omarchy; do
  profile_lua="$repo_dir/stow/$profile/hyprland/.config/hypr/profile.lua"
  input_lua="$repo_dir/stow/$profile/hyprland/.config/hypr/input.lua"
  if [[ "$profile" == "profile-nox-omarchy" ]]; then
    input_lua="$repo_dir/stow/$profile/hyprland/.config/hypr/dotfiles/nox-input.lua"
  fi
  if [[ -f "$profile_lua" ]] && grep -q 'vrr = 1' "$profile_lua"; then
    printf 'ok Omarchy 4 profile policy: %s\n' "$profile"
  else
    printf 'bad Omarchy 4 profile policy: %s\n' "$profile" >&2
    failed=1
  fi
  if grep -q 'tap_to_click = true' "$input_lua"; then
    printf 'ok explicit tap-to-click: %s\n' "$profile"
  else
    printf 'bad explicit tap-to-click: %s\n' "$profile" >&2
    failed=1
  fi
  if [[ "$profile" == "profile-nox-omarchy" ]]; then
    if grep -q 'altwin:swap_alt_win' "$input_lua"; then
      if grep -Fq 'name = "at-translated-set-2-keyboard"' "$input_lua" &&
        grep -Fq 'kb_options = base_kb_options' "$input_lua" &&
        awk '/^hl.device\(\{/{device=1} device && /kb_options = built_in_kb_options/{found=1} END{exit !found}' "$input_lua" &&
        ! sed -n '/^hl.config({/,/^})/p' "$input_lua" | grep -q 'altwin:swap_alt_win'; then
        printf 'ok NOX Alt/Super swap is limited to its physical keyboard\n'
      else
        printf 'bad NOX Alt/Super swap must not affect virtual keyboards\n' >&2
        failed=1
      fi
    else
      printf 'bad NOX Alt/Super swap missing from %s\n' "$input_lua" >&2
      failed=1
    fi
  fi
done

nox_profile_lua="$repo_dir/stow/profile-nox-omarchy/hyprland/.config/hypr/profile.lua"
if grep -Fq 'brave-bin' "$repo_dir/packages/profile-nox-omarchy/pacman.txt" &&
  grep -Fq 'o.rebind("ALT + B", "Brave", "uwsm-app -- brave")' "$nox_profile_lua" &&
  grep -Fq 'Reset input stack' "$nox_profile_lua"; then
  printf 'ok NOX Brave package/shortcut and Fornax input-reset shortcut\n'
else
  printf 'bad NOX is missing Brave or the Fornax input-reset shortcut\n' >&2
  failed=1
fi

fornax_monitor="$repo_dir/stow/profile-fornax-omarchy/hyprland/.config/hypr/monitors.lua"
if grep -q '^local omarchy_monitor_scale = ' "$fornax_monitor" &&
  grep -q '^hl.monitor({ output = "", mode = "preferred", position = "auto", scale = omarchy_monitor_scale })$' "$fornax_monitor"; then
  printf 'ok fornax monitor scale is Display-panel persistent\n'
else
  printf 'bad fornax monitor persistence in %s\n' "$fornax_monitor" >&2
  failed=1
fi

omarchy_bindings="$repo_dir/stow/os-omarchy/hyprland/.config/hypr/dotfiles/bindings.lua"
if grep -q 'bind_exec(.*code:' "$omarchy_bindings"; then
  printf 'bad Omarchy 4 Lua binding uses nonfunctional code:N key in %s\n' "$omarchy_bindings" >&2
  failed=1
else
  printf 'ok Omarchy 4 Lua bindings use symbolic keys\n'
fi

if grep -Fq 'unbind("ALT + SPACE")' "$omarchy_bindings" &&
  grep -Fq 'unbind("SUPER + CTRL + X")' "$omarchy_bindings" &&
  grep -Fq 'bind_exec("ALT + grave", "Toggle dictation"' "$omarchy_bindings"; then
  printf 'ok shared dictation shortcut is Alt+grave\n'
else
  printf 'bad shared dictation shortcut is not Alt+grave\n' >&2
  failed=1
fi

if [[ -f "$repo_dir/stow/os-omarchy/peripherals/.config/omarchy/plugins/jfranco.peripherals/BarWidget.qml" ]] &&
  [[ -f "$repo_dir/stow/os-omarchy/peripherals/.config/omarchy/peripheral-services.json" ]] &&
  [[ ! -f "$repo_dir/stow/profile-nox-omarchy/peripherals/.config/omarchy/plugins/jfranco.peripherals/BarWidget.qml" ]] &&
  grep -Fq 'Toggle {' "$repo_dir/stow/os-omarchy/peripherals/.config/omarchy/plugins/jfranco.peripherals/BarWidget.qml"; then
  printf 'ok peripheral-services widget and service list are shared across Omarchy\n'
else
  printf 'bad peripheral-services widget must be shared and use on/off switches\n' >&2
  failed=1
fi

for profile_dir in "$repo_dir"/stow/profile-*-omarchy; do
  profile="${profile_dir##*/}"
  shell_config="$repo_dir/stow/$profile/omarchy/.config/omarchy/shell.json"
  if [[ -f "$shell_config" ]] &&
    jq -e '
      .bar.layout.left[0].id == "evindor.keystroke" and
      any(.bar.layout.centerBegin[]; .id == "omarchy.indicators" and .alwaysShow != true) and
      .bar.layout.center[0].id == "jfranco.peripherals" and
      .bar.layout.center[1].id == "omarchy.clock" and
      (["omarchy.weather","omarchy.elsewhen","omarchy.system-update"] - [.bar.layout.centerEnd[].id] == []) and
      (["omarchy.agents","omarchy.camera","omarchy.keyboard-layout","omarchy.tray","omarchy.network","omarchy.audio","omarchy.bluetooth","omarchy.monitor","omarchy.power","omarchy.mv7plus"] - [.bar.layout.right[].id] == []) and
      any(.bar.layout.right[]; .id == "crmne.omastats" and .modules == "cpu,memory,sensors" and
        .barSensors == "cpu" and .barLabels == "inline" and .publicIp == false) and
      any(.plugins[]; .id == "crmne.omastats") and
      any(.plugins[]?; .id == "ehlxr.quickswitch") and
      any(.bar.layout[][]?; .id == "omarchy.clock" and
        .format == "MMM d h:mm AP" and (.formatAlt | startswith("d MMMM")))
    ' "$shell_config" >/dev/null; then
    printf 'ok %s: Omarchy bar, hover indicators, launcher and OmaStats\n' "$profile"
  else
    printf 'bad %s is missing managed Omarchy shell preferences\n' "$profile" >&2
    failed=1
  fi
done

stats_plugin="$repo_dir/stow/os-omarchy/omarchy/.config/omarchy/plugins/crmne.omastats"
if [[ -f "$stats_plugin/manifest.json" ]] &&
  jq -e '.id == "crmne.omastats" and .version == "1.9.2"' "$stats_plugin/manifest.json" >/dev/null &&
  [[ ! -e "$repo_dir/stow/os-omarchy/omarchy/.config/omarchy/plugins/jfranco.system-stats" ]] &&
  [[ ! -e "$repo_dir/stow/os-omarchy/scripts/.local/bin/dotfiles-system-stats" ]] &&
  ! grep -RqsF 'jfranco.system-stats' "$repo_dir/stow/profile-fornax-omarchy"; then
  if (cd "$stats_plugin" && sha256sum --check --strict bin/omastats-sampler.sha256 bin/omastats-sampler-aarch64.sha256 >/dev/null); then
    printf 'ok pinned OmaStats v1.9.2 snapshot and bundled binary checksums\n'
  else
    printf 'bad OmaStats bundled sampler checksum\n' >&2
    failed=1
  fi
else
  printf 'bad old system-stats widget remains or OmaStats snapshot is missing\n' >&2
  failed=1
fi

if [[ -e "$repo_dir/stow/os-omarchy/omarchy/.config/omarchy/shell.json" ]]; then
  printf 'bad Omarchy shell.json must be host-profile-owned\n' >&2
  failed=1
fi

wallpaper_refresh="$(sed -n '/^refresh_after_apply()/,/^refresh_desktop_caches()/p' "$repo_dir/scripts/dotfiles")"
if ! grep -Fq "configure_wallpaper_rotation \"\$dry\"" <<<"$wallpaper_refresh" ||
  grep -Fq 'profile-nox-omarchy' <<<"$wallpaper_refresh"; then
  printf 'bad wallpaper rotation is still skipped on NOX\n' >&2
  failed=1
else
  printf 'ok wallpaper rotation is configured on every Omarchy profile\n'
fi

if grep -RqsE 'hyprctl dispatch [a-z]' "$repo_dir/stow/os-omarchy/scripts/bin"; then
  printf 'bad legacy Hyprland dispatcher syntax in Omarchy scripts\n' >&2
  failed=1
else
  printf 'ok Omarchy scripts use Lua dispatcher expressions\n'
fi

if grep -RqsE '^wezterm(-git)?($|[[:space:]])' "$repo_dir/packages"; then
  printf 'bad package declaration: wezterm found\n' >&2
  failed=1
else
  printf 'ok no wezterm package declarations\n'
fi

check_forbidden_aur_packages
check_package_duplicates
check_pacman_aur_overlap
check_pacman_declarations
check_bootstrap_prereqs_declared

if grep -Eq 'powerprofilesctl|hypridle|stay-awake' "$repo_dir/stow/profile-nox-omarchy/hyprland/.config/hypr/profile.lua" ||
  [[ -e "$repo_dir/stow/profile-nox-omarchy/hypridle/.config/hypr/hypridle.conf" ]]; then
  printf 'bad NOX must allow Omarchy to manage idle and power\n' >&2
  failed=1
fi
fornax_policy="$repo_dir/stow/profile-fornax-omarchy/hyprland/.config/hypr/profile.lua"
if ! grep -q 'powerprofilesctl set balanced' "$fornax_policy" || ! grep -q 'exec hypridle' "$fornax_policy"; then
  printf 'bad FORNAX workstation idle/power policy\n' >&2
  failed=1
fi
check_hypridle_timeouts profile-fornax-omarchy 180,600,900,600,2100,3600,7200

stale_profile="laptop-personal"
if grep -Rqs \
  --exclude-dir=.git \
  --exclude-dir=tests \
  --exclude='*.tmp' \
  "${stale_profile}-omarchy" "$repo_dir"; then
  printf 'bad stale profile reference: %s-omarchy\n' "$stale_profile" >&2
  failed=1
else
  printf 'ok no stale laptop-personal profile references\n'
fi

if [[ $failed -eq 0 && $warned -eq 1 ]]; then
  printf 'ok profile validation passed with warnings\n'
fi

exit "$failed"
