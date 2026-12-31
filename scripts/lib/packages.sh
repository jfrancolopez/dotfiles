#!/usr/bin/env bash
# Package helpers. Source after lib/common.sh.

package_file_items() {
  local f
  while read -r f; do
    [[ -z "$f" ]] && continue
    sed -e 's/#.*//' -e 's/[[:space:]]*$//' "$f"
  done | awk 'NF'
}

dedupe_packages() { awk '!seen[$0]++'; }

# desired_packages — prints the deduped, ordered set of declared packages
# for this machine (global + os + profile), ignoring blank/comment lines.
desired_packages() {
  case "$(detect_os)" in
    omarchy) { desired_pacman_packages; desired_aur_packages; } | dedupe_packages ;;
    debian|ubuntu) desired_apt_packages ;;
    macos) { desired_brew_packages; desired_cask_packages; } | dedupe_packages ;;
  esac
}

desired_pacman_packages() { resolve_package_files pacman | package_file_items | dedupe_packages; }

desired_aur_packages() { resolve_package_files aur | package_file_items | dedupe_packages; }

# Reviewed AUR builds are optional, so they cannot fail a fresh install.
required_packages() {
  if [[ "$(detect_os)" == omarchy ]]; then desired_pacman_packages; else desired_packages; fi
}

desired_apt_packages() { resolve_package_files apt | package_file_items | dedupe_packages; }

desired_brew_packages() { resolve_package_files brew | package_file_items | dedupe_packages; }

desired_cask_packages() { resolve_package_files cask | package_file_items | dedupe_packages; }

desired_mas_packages() { resolve_package_files mas | package_file_items | dedupe_packages; }

# pkg_manager — echoes the native installer command base for this OS.
# On macOS this is the formula installer; casks use `brew install --cask`.
pkg_manager() {
  case "$(detect_os)" in
    omarchy) echo "sudo pacman -S --needed" ;;
    debian|ubuntu) echo "sudo apt-get install -y" ;;
    macos) echo "brew install" ;;
    *) echo "" ;;
  esac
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
    git|stow|tmux|fzf|fd|ripgrep|jq|bat|eza|fastfetch|btop|htop|ncdu|git-delta|direnv|tldr|neovim|zsh|curl|bash|wget|nano|ca-certificates|shellcheck|atuin|networkmanager|tailscale|playerctl|pamixer|power-profiles-daemon|hypridle|iw|ghostty|alacritty|vivaldi|firefox|gsimplecal|zoxide|yazi|satty|socat|restic|age|msmtp|obsidian|kdeconnect|wl-clipboard|libnotify|pacman|base-devel) return 0 ;;
    *) return 1 ;;
  esac
}

validate_package_source_overlap() {
  local failed=0 pkg
  while read -r pkg; do
    [[ -z "$pkg" ]] && continue
    warn "package declared in both pacman and AUR: $pkg"
    warn "declare the package in pacman.txt or aur.txt, not both"
    failed=1
  done < <(comm -12 <(desired_pacman_packages | sort -u) <(desired_aur_packages | sort -u))
  return "$failed"
}

validate_pacman_package_names() {
  local failed=0 pkg
  while read -r pkg; do
    [[ -z "$pkg" ]] && continue
    if known_aur_package "$pkg"; then
      warn "$pkg is declared as pacman but was not found."
      warn "Move it to aur.txt or choose a valid pacman package."
      failed=1
    elif command -v pacman >/dev/null 2>&1 &&
      ! pacman -T "$pkg" >/dev/null 2>&1 && ! pacman -Si "$pkg" >/dev/null 2>&1; then
      warn "$pkg is declared as pacman but was not found."
      warn "Move it to aur.txt or choose a valid pacman package."
      failed=1
    fi
  done < <(desired_pacman_packages)
  return "$failed"
}

validate_aur_package_names() {
  local failed=0 pkg
  while read -r pkg; do
    [[ -z "$pkg" ]] && continue
    if [[ "$pkg" == *-git ]] && ! allowed_source_aur_package "$pkg"; then
      warn "forbidden source AUR package declaration: $pkg"
      warn "prefer official repos, then binary packages, then *-bin; source builds require an explicit override"
      failed=1
    elif [[ "$pkg" != *-bin ]] && ! allowed_source_aur_package "$pkg"; then
      warn "non-binary AUR package declaration requires review: $pkg"
      warn "prefer an official repo package or maintained *-bin package when available"
      failed=1
    fi
    if known_aur_package "$pkg"; then
      continue
    elif known_pacman_package "$pkg"; then
      warn "forbidden AUR package declaration: $pkg belongs in pacman.txt"
      failed=1
    elif command -v pacman >/dev/null 2>&1 && pacman -Si "$pkg" >/dev/null 2>&1; then
      warn "forbidden AUR package declaration: $pkg exists in official repos; move it to pacman.txt"
      failed=1
    fi
  done < <(desired_aur_packages)
  return "$failed"
}

validate_package_declarations() {
  local failed=0
  case "$(detect_os)" in
    omarchy)
      validate_package_source_overlap || failed=1
      validate_pacman_package_names || failed=1
      validate_aur_package_names || failed=1
      ;;
    macos)
      validate_macos_package_declarations || failed=1
      ;;
  esac
  return "$failed"
}

# A package name must appear in brew.txt or cask.txt, never both. Tap-qualified
# names (tap/repo/name) compare by their short name.
validate_macos_package_declarations() {
  local failed=0 pkg
  while read -r pkg; do
    [[ -z "$pkg" ]] && continue
    warn "package declared in both brew and cask: $pkg"
    warn "declare the package in brew.txt or cask.txt, not both"
    failed=1
  done < <(comm -12 \
    <(desired_brew_packages | sed 's|.*/||' | sort -u) \
    <(desired_cask_packages | sed 's|.*/||' | sort -u))
  while read -r pkg; do
    [[ -z "$pkg" ]] && continue
    if ! [[ "$pkg" =~ ^[0-9]+$ ]]; then
      warn "mas.txt entries must be numeric App Store ids: $pkg"
      failed=1
    fi
  done < <(desired_mas_packages)
  return "$failed"
}
