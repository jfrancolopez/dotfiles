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
assert_contains 'Optional AUR packages deferred:' "$repo_dir/scripts/dotfiles"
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
