#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

fail() {
  printf 'fail: %s\n' "$*" >&2
  exit 1
}

assert_contains() {
  local needle="$1" file="$2"
  grep -Fq -- "$needle" "$file" || fail "missing '$needle' in $file"
}

assert_not_contains() {
  local needle="$1" file="$2"
  if grep -Fq -- "$needle" "$file"; then
    fail "unexpected '$needle' in $file"
  fi
}

assert_line() {
  local needle="$1"
  grep -Fxq -- "$needle" || fail "missing package line: $needle"
}

assert_no_line() {
  local needle="$1"
  if grep -Fxq -- "$needle"; then
    fail "unexpected package line: $needle"
  fi
}

assert_not_contains 'makepkg' "$repo_dir/scripts/lib/packages.sh"
assert_not_contains 'paru' "$repo_dir/scripts/lib/packages.sh"
assert_not_contains 'fetch --dry-run' "$repo_dir/scripts/bootstrap.sh"
assert_not_contains 'fetch --dry-run' "$repo_dir/scripts/dotfiles"
assert_not_contains '(-Syu ' "$repo_dir/scripts/bootstrap.sh"
assert_contains 'Optional AUR packages (separate install):' "$repo_dir/scripts/dotfiles"
# shellcheck disable=SC2016
assert_contains 'sudo pacman "${pacman_install_args[@]}"' "$repo_dir/scripts/bootstrap.sh"

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

mkdir -p "$tmp/bin"
cat >"$tmp/bin/hostname" <<'EOF'
#!/usr/bin/env bash
printf 'NOX\n'
EOF
chmod +x "$tmp/bin/hostname"
PATH="$tmp/bin:$PATH"

mkdir -p \
  "$tmp/packages/global" \
  "$tmp/packages/os-omarchy" \
  "$tmp/packages/profile-test-omarchy"

printf '%s\n' stow git >"$tmp/packages/global/pacman.txt"
printf '%s\n' ca-certificates >"$tmp/packages/os-omarchy/pacman.txt"
printf '%s\n' profile-pacman-package >"$tmp/packages/profile-test-omarchy/pacman.txt"
printf '%s\n' profile-browser-bin >"$tmp/packages/os-omarchy/aur.txt"
printf '%s\n' profile-aur-package >"$tmp/packages/profile-test-omarchy/aur.txt"

export DOTFILES_DIR="$tmp"
export DOTFILES_PROFILE=profile-test-omarchy

# shellcheck disable=SC1091
. "$repo_dir/scripts/lib/common.sh"
# shellcheck disable=SC1091
. "$repo_dir/scripts/lib/packages.sh"

# shellcheck disable=SC2218
[[ "$(detect_hostname)" == "nox" ]] || fail 'detect_hostname did not normalize uppercase hostnames'

detect_os() { printf 'omarchy\n'; }
detect_hostname() { printf 'test\n'; }

desired_pacman_packages | assert_line stow
desired_pacman_packages | assert_line profile-pacman-package
desired_pacman_packages | assert_no_line profile-browser-bin
desired_aur_packages | assert_line profile-browser-bin
desired_aur_packages | assert_line profile-aur-package
desired_aur_packages | assert_no_line stow

printf '%s\n' stow >"$tmp/packages/profile-test-omarchy/aur.txt"
if validate_aur_package_names >/dev/null 2>&1; then
  fail 'forbidden AUR package stow was accepted'
fi

printf '%s\n' espanso-wayland >"$tmp/packages/profile-test-omarchy/pacman.txt"
if validate_pacman_package_names >/dev/null 2>&1; then
  fail 'known AUR package espanso-wayland was accepted in pacman.txt'
fi

printf '%s\n' profile-aur-package >"$tmp/packages/profile-test-omarchy/aur.txt"
if validate_aur_package_names >/dev/null 2>&1; then
  fail 'non-binary AUR package was accepted without override'
fi

printf '%s\n' profile-package-git >"$tmp/packages/profile-test-omarchy/aur.txt"
if validate_aur_package_names >/dev/null 2>&1; then
  fail 'source AUR package was accepted without override'
fi

printf '%s\n' espanso-wayland >"$tmp/packages/profile-test-omarchy/aur.txt"
validate_aur_package_names >/dev/null 2>&1 || fail 'documented Espanso source-build exception was rejected'

if command -v stow >/dev/null 2>&1; then
  (
    export HOME="$tmp/home" DOTFILES_STOW_CONFLICTS=skip
    fixture="$tmp/stow/global/desktop/.config"
    mkdir -p "$HOME/.config" "$fixture/native"
    printf '%s\n' native >"$HOME/.config/native.conf"
    printf '%s\n' replacement >"$fixture/native.conf"
    printf '%s\n' owned >"$fixture/native/reserved"
    printf '%s\n' personal >"$fixture/personal.conf"
    printf '%s\n' .config/native.conf .config/native >"$tmp/packages/profile-test-omarchy/stow-keep-local.txt"

    # shellcheck disable=SC1091
    . "$repo_dir/scripts/lib/stow.sh"

    output="$(stow_one_package global desktop --no --verbose)" || fail 'native exclusions did not work in the plan'
    [[ "$output" != *'simulation mode'* ]] || fail 'plan printed the simulation banner'
    [[ "$output" == *'personal.conf'* && "$output" != *'native.conf'* ]] || fail 'plan did not honor the native exclusions'
    [[ ! -e "$HOME/.config/personal.conf" ]] || fail 'dry run created a link'
    printf '%s\n' conflicting >"$HOME/.config/personal.conf"
    if stow_one_package global desktop --no >/dev/null 2>&1; then
      fail 'dry run accepted an unlisted conflict'
    fi
    rm "$HOME/.config/personal.conf"
    stow_one_package global desktop || fail 'real apply did not honor the same native exclusions'
    [[ "$(cat "$HOME/.config/native.conf")" == native && ! -e "$HOME/.config/native/reserved" &&
      -L "$HOME/.config/personal.conf" ]] || fail 'real apply changed a native path or omitted the personal link'

    shared_widget="$tmp/stow/os-omarchy/peripherals/.config/omarchy/plugins/jfranco.peripherals/BarWidget.qml"
    old_widget="$tmp/stow/profile-nox-omarchy/peripherals/.config/omarchy/plugins/jfranco.peripherals/BarWidget.qml"
    widget_link="$HOME/.config/omarchy/plugins/jfranco.peripherals/BarWidget.qml"
    mkdir -p "$(dirname "$shared_widget")" "$(dirname "$widget_link")"
    printf '%s\n' 'shared widget' >"$shared_widget"
    ln -s "$old_widget" "$widget_link"
    output="$(stow_one_package os-omarchy peripherals --no --verbose)" ||
      fail 'dry run rejected the obsolete NOX widget symlink'
    [[ -L "$widget_link" && "$output" == *'WOULD MIGRATE'* ]] ||
      fail 'dry run changed or failed to report the obsolete NOX widget symlink'
    stow_one_package os-omarchy peripherals ||
      fail 'shared Omarchy widget did not replace the obsolete NOX symlink'
    [[ -L "$widget_link" && "$(readlink -f "$widget_link")" == "$shared_widget" ]] ||
      fail 'shared Omarchy widget was not linked after migration'

    profile_shell="$tmp/stow/profile-test-omarchy/omarchy/.config/omarchy/shell.json"
    old_shared_shell="$tmp/stow/os-omarchy/omarchy/.config/omarchy/shell.json"
    shell_link="$HOME/.config/omarchy/shell.json"
    mkdir -p "$(dirname "$profile_shell")" "$(dirname "$shell_link")"
    printf '%s\n' 'profile shell config' >"$profile_shell"
    ln -s "$old_shared_shell" "$shell_link"
    output="$(stow_one_package profile-test-omarchy omarchy --no --verbose)" ||
      fail 'dry run rejected the obsolete shared shell config symlink'
    [[ -L "$shell_link" && "$output" == *'WOULD MIGRATE: obsolete shared shell config link'* ]] ||
      fail 'dry run changed or failed to report the obsolete shared shell config symlink'
    stow_one_package profile-test-omarchy omarchy ||
      fail 'profile shell config did not replace the obsolete shared symlink'
    [[ -L "$shell_link" && "$(readlink -f "$shell_link")" == "$profile_shell" ]] ||
      fail 'profile shell config was not linked after migration'

    stats_package="$tmp/stow/os-omarchy/omarchy"
    stats_manifest="$stats_package/.config/omarchy/plugins/crmne.omastats/manifest.json"
    retired_widget_source="$stats_package/.config/omarchy/plugins/jfranco.system-stats/BarWidget.qml"
    retired_widget_target="$HOME/.config/omarchy/plugins/jfranco.system-stats/BarWidget.qml"
    mkdir -p "$(dirname "$stats_manifest")" "$(dirname "$retired_widget_target")"
    printf '%s\n' '{"id":"crmne.omastats"}' >"$stats_manifest"
    ln -s "$retired_widget_source" "$retired_widget_target"
    output="$(stow_one_package os-omarchy omarchy --no --verbose)" ||
      fail 'dry run rejected the obsolete system-stats widget symlink'
    [[ -L "$retired_widget_target" && "$output" == *'WOULD RETIRE: obsolete system-stats symlink'* ]] ||
      fail 'dry run changed or failed to report the obsolete system-stats widget symlink'
    stow_one_package os-omarchy omarchy ||
      fail 'OmaStats package did not retire the old system-stats widget symlink'
    [[ ! -L "$retired_widget_target" && -L "$HOME/.config/omarchy/plugins/crmne.omastats/manifest.json" ]] ||
      fail 'old system-stats widget remained or OmaStats was not linked'

    retired_stats_script="$HOME/.local/bin/dotfiles-system-stats"
    retired_stats_source="$tmp/stow/os-omarchy/scripts/.local/bin/dotfiles-system-stats"
    mkdir -p "$HOME/.local/bin" "$tmp/stow/os-omarchy/scripts/.local/bin"
    printf '%s\n' '#!/usr/bin/env bash' >"$tmp/stow/os-omarchy/scripts/.local/bin/dotfiles-placeholder"
    ln -s "$retired_stats_source" "$retired_stats_script"
    output="$(stow_one_package os-omarchy scripts --no --verbose)" ||
      fail 'dry run rejected the obsolete system-stats command symlink'
    [[ -L "$retired_stats_script" && "$output" == *'WOULD RETIRE: obsolete system-stats symlink'* ]] ||
      fail 'dry run changed or failed to report the obsolete system-stats command symlink'
    stow_one_package os-omarchy scripts ||
      fail 'scripts package did not retire the obsolete system-stats command symlink'
    [[ ! -L "$retired_stats_script" && -L "$HOME/.local/bin/dotfiles-placeholder" ]] ||
      fail 'obsolete system-stats command remained or the scripts package was not applied'
  )
fi

mkdir -p \
  "$tmp/packages/os-macos" \
  "$tmp/packages/profile-test-macos"

printf '%s\n' git stow >"$tmp/packages/global/brew.txt"
printf '%s\n' stow felixkratz/formulae/borders >"$tmp/packages/os-macos/brew.txt"
printf '%s\n' ghostty >"$tmp/packages/os-macos/cask.txt"
printf '%s\n' rectangle >"$tmp/packages/profile-test-macos/cask.txt"

export DOTFILES_PROFILE=profile-test-macos
detect_os() { printf 'macos\n'; }
detect_hostname() { printf 'test\n'; }

expected_macos_packages=$'git\nstow\nfelixkratz/formulae/borders\nghostty\nrectangle'
actual_macos_packages="$(desired_packages)"
[[ "$actual_macos_packages" == "$expected_macos_packages" ]] || fail 'macos packages were not resolved in layer/source order with dedupe'

validate_macos_package_declarations >/dev/null 2>&1 || fail 'valid macos brew/cask declarations were rejected'
printf '%s\n' borders >"$tmp/packages/profile-test-macos/cask.txt"
if validate_macos_package_declarations >/dev/null 2>&1; then
  fail 'macos brew/cask overlap by short name was accepted'
fi
if validate_package_declarations >/dev/null 2>&1; then
  fail 'generic package validation accepted macos brew/cask overlap'
fi

printf 'ok package bootstrap tests\n'
