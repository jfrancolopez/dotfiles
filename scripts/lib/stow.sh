#!/usr/bin/env bash
# Stow helpers. Source after lib/common.sh.

require_stow() {
  if command -v stow >/dev/null 2>&1; then
    return 0
  fi
  err "GNU Stow is not installed; run 'dotfiles update' or install package 'stow'"
  return 1
}

stow_package_conflicts() {
  local layer="$1" pkg="$2"
  shift 2
  local pkg_dir="$DOTFILES_DIR/stow/$layer/$pkg"
  local src rel target link_target src_resolved target_resolved keep
  [[ -d "$pkg_dir" ]] || return 0
  while IFS= read -r -d '' src; do
    rel="${src#"$pkg_dir"/}"
    for keep in "$@"; do
      case "$rel" in "$keep"|"$keep/"*) continue 2 ;; esac
    done
    target="$HOME/$rel"
    if [[ ! -e "$target" && ! -L "$target" ]]; then
      continue
    fi
    if [[ -L "$target" ]]; then
      link_target="$(readlink "$target")"
      if [[ "$link_target" == "$src" || "$link_target" == "${src#"$HOME"/}" ]]; then
        continue
      fi
    fi
    if [[ -L "$target" ]]; then
      src_resolved="$(readlink -f "$src" 2>/dev/null || true)"
      target_resolved="$(readlink -f "$target" 2>/dev/null || true)"
      if [[ -n "$src_resolved" && "$src_resolved" == "$target_resolved" ]]; then
        continue
      fi
    fi
    printf '%s\n' "$target"
  done < <(find "$pkg_dir" \( -type f -o -type l \) -print0)
}

stow_backup_conflicts() {
  local backup_root="$1" target rel dest
  shift
  for target in "$@"; do
    rel="${target#"$HOME"/}"
    dest="$backup_root/$rel"
    if [[ -e "$dest" || -L "$dest" ]]; then
      err "backup already exists: $dest"
      return 1
    fi
    (umask 077; mkdir -p "$(dirname "$dest")") || return 1
    mv -- "$target" "$dest" || return 1
  done
}

stow_conflict_choice() {
  local layer="$1" pkg="$2" choice="${stow_policy:-${DOTFILES_STOW_CONFLICTS:-}}"
  shift 2
  case "$choice" in
    backup|skip|adopt) printf '%s\n' "$choice"; return 0 ;;
    ""|ask) ;;
    *) warn "unknown DOTFILES_STOW_CONFLICTS=$choice; using safe conflict handling" ;;
  esac

  if ! have_tty; then
    warn "stow conflicts for $layer/$pkg and no TTY available; skipping package"
    warn "set DOTFILES_STOW_CONFLICTS=backup to allow non-interactive backup+stow"
    printf 'skip\n'
    return 0
  fi

  {
    printf '\nStow conflicts detected for %s/%s:\n' "$layer" "$pkg"
    printf '  %s\n' "$@"
    printf '\nChoose:\n'
    printf '  1) backup existing files and stow repo version [recommended]\n'
    printf '  2) skip this package\n'
    printf '  3) adopt existing files into repo [advanced]\n'
    printf '  4) back up this and ALL remaining conflicts for this run\n'
    printf 'Selection [1]: '
  } >/dev/tty
  IFS= read -r choice </dev/tty || choice=skip
  case "${choice:-1}" in
    1|backup|b|B) printf 'backup\n' ;;
    2|skip|s|S) printf 'skip\n' ;;
    3|adopt|a|A) printf 'adopt\n' ;;
    4) printf 'backup-all\n' ;;
    *) warn "unknown choice '$choice'; skipping $layer/$pkg"; printf 'skip\n' ;;
  esac
}

stow_one_package() {
  local layer="$1" pkg="$2"
  shift 2 || true
  local dir="$DOTFILES_DIR/stow/$layer" action backup_root keep keep_file pattern output
  local rel target stale_source target_resolved stale_resolved
  local conflicts=() kept_paths=() migrated_paths=() legacy_shell_paths=() retired_candidates=() retired_paths=() stow_args=(--no-folding)
  keep_file="$DOTFILES_DIR/packages/${stow_profile:-$(active_profile)}/stow-keep-local.txt"
  if [[ -r "$keep_file" ]]; then
    while IFS= read -r keep; do
      [[ -n "$keep" && "$keep" != \#* ]] || continue
      [[ -e "$dir/$pkg/$keep" || -L "$dir/$pkg/$keep" ]] || continue
      kept_paths+=("$keep")
      # Quote the literal path for Stow's Perl regular expression.
      # shellcheck disable=SC2001
      pattern="$(sed 's/[][\\.^$*+?(){}|]/\\&/g' <<<"$keep")"
      stow_args+=("--ignore=^${pattern}$")
    done <"$keep_file"
  fi
  if [[ "$layer/$pkg" == "os-omarchy/espanso" && -L "$HOME/.config/espanso" ]]; then
    warn "Espanso has a linked config directory; migrate it to a private directory (docs/espanso.md)"
    return 1
  fi
  # The peripherals plugin moved from NOX's profile into the shared Omarchy
  # layer. Retire only dangling links that still resolve to those exact,
  # now-removed profile source paths. Keep dry-runs non-mutating by asking Stow
  # to ignore these source paths and reporting the planned migration.
  if [[ "$layer/$pkg" == "os-omarchy/peripherals" ]]; then
    for rel in \
      .config/autostart/org.kde.kdeconnect.daemon.desktop \
      .config/omarchy/plugins/jfranco.peripherals/BarWidget.qml \
      .config/omarchy/plugins/jfranco.peripherals/i18n/en.json \
      .config/omarchy/plugins/jfranco.peripherals/manifest.json; do
      target="$HOME/$rel"
      stale_source="$DOTFILES_DIR/stow/profile-nox-omarchy/peripherals/$rel"
      if [[ -L "$target" && ! -e "$stale_source" && ! -L "$stale_source" ]]; then
        target_resolved="$(realpath -m -- "$target")"
        stale_resolved="$(realpath -m -- "$stale_source")"
        if [[ "$target_resolved" == "$stale_resolved" ]]; then
          migrated_paths+=("$rel")
          # shellcheck disable=SC2001
          pattern="$(sed 's/[][\\.^$*+?(){}|]/\\&/g' <<<"$rel")"
          if [[ " $* " == *" --no "* ]]; then
            stow_args+=("--ignore=^${pattern}$")
          fi
        fi
      fi
    done
  fi
  # Shell layouts used to be stowed from the shared Omarchy layer. They are
  # now profile-owned so each machine can preserve its own bar while sharing
  # the same managed clock, launcher, and plugin settings. Retire only the
  # dangling link to that exact old source.
  if [[ "$pkg" == "omarchy" && "$layer" == profile-*-omarchy ]]; then
    rel=".config/omarchy/shell.json"
    target="$HOME/$rel"
    stale_source="$DOTFILES_DIR/stow/os-omarchy/omarchy/$rel"
    if [[ -L "$target" && ! -e "$stale_source" ]]; then
      target_resolved="$(realpath -m -- "$target")"
      stale_resolved="$(realpath -m -- "$stale_source")"
      if [[ "$target_resolved" == "$stale_resolved" ]]; then
        legacy_shell_paths+=("$rel")
        # shellcheck disable=SC2001
        pattern="$(sed 's/[][\\.^$*+?(){}|]/\\&/g' <<<"$rel")"
        if [[ " $* " == *" --no "* ]]; then
          stow_args+=("--ignore=^${pattern}$")
        fi
      fi
    fi
  fi
  # Remove only dangling links to these exact retired Stow sources.
  case "$layer/$pkg" in
    os-omarchy/hyprland)
      retired_candidates=(
        .config/hypr/{.gitkeep,bindings.conf,looknfeel.conf}
        .config/hypr/conf.d/{40-macos-like-keybindings,99-omarchy-keymap,99-personal}.conf
      )
      ;;
    profile-fornax-omarchy/hyprland|profile-nox-omarchy/hyprland)
      retired_candidates=(
        .config/hypr/{autostart,input,monitors}.conf
        .config/hypr/conf.d/{20-monitors,25-input,30-autostart,40-power,50-input-alt-super}.conf
      )
      if [[ "$layer" == profile-fornax-omarchy ]]; then
        retired_candidates+=(.config/hypr/conf.d/{35-input-recovery,60-calendar}.conf .config/hypr/monitors.lua.bak.1796649864)
      fi
      ;;
    os-omarchy/omarchy)
      retired_candidates=(.config/omarchy/plugins/jfranco.{menu,system-stats}/{BarWidget.qml,manifest.json})
      ;;
    os-omarchy/scripts)
      retired_candidates=(.local/bin/dotfiles-system-stats)
      ;;
  esac
  for rel in "${retired_candidates[@]}"; do
    target="$HOME/$rel"
    stale_source="$DOTFILES_DIR/stow/$layer/$pkg/$rel"
    if [[ -L "$target" && ! -e "$target" && ! -e "$stale_source" && ! -L "$stale_source" ]]; then
      target_resolved="$(realpath -m -- "$target")"
      stale_resolved="$(realpath -m -- "$stale_source")"
      if [[ "$target_resolved" == "$stale_resolved" ]]; then
        retired_paths+=("$rel")
      fi
    fi
  done
  if [[ " $* " == *" --no "* ]]; then
    if ! output="$(stow "${stow_args[@]}" --dir="$dir" --target="$HOME" "$@" "$pkg" 2>&1)"; then
      printf '%s\n' "$output" >&2
      return 1
    fi
    # GNU Stow emits this banner once per package, even without --verbose.
    sed '/^WARNING: in simulation mode so not modifying filesystem\.$/d' <<<"$output"
    for rel in "${migrated_paths[@]}"; do
      printf 'WOULD MIGRATE: obsolete NOX-only symlink %s to the shared Omarchy layer\n' "$rel"
    done
    for rel in "${legacy_shell_paths[@]}"; do
      printf 'WOULD MIGRATE: obsolete shared shell config link %s to the profile layer\n' "$rel"
    done
    for rel in "${retired_paths[@]}"; do
      printf 'WOULD RETIRE: obsolete Stow symlink %s\n' "$rel"
    done
    return 0
  fi

  mapfile -t conflicts < <(stow_package_conflicts "$layer" "$pkg" "${kept_paths[@]}" "${migrated_paths[@]}" "${legacy_shell_paths[@]}")
  if [[ "${#conflicts[@]}" -gt 0 ]]; then
    action="$(stow_conflict_choice "$layer" "$pkg" "${conflicts[@]}")"
    case "$action" in
      backup|backup-all)
        if [[ "$action" == backup-all ]]; then
          stow_policy=backup
        fi
        backup_root="${stow_backup_base:-${DOTFILES_BACKUP_DIR:-$HOME/.dotfiles-backup/$(date +%Y-%m-%d-%H%M%S)-$$}}"
        info "backing up ${#conflicts[@]} conflict(s) for $layer/$pkg to $backup_root"
        stow_backup_conflicts "$backup_root" "${conflicts[@]}" || return 1
        ;;
      adopt)
        warn "adopting existing files into repo for $layer/$pkg"
        for rel in "${migrated_paths[@]}"; do rm -- "$HOME/$rel"; done
        for rel in "${legacy_shell_paths[@]}"; do rm -- "$HOME/$rel"; done
        stow "${stow_args[@]}" --dir="$dir" --target="$HOME" --adopt "$@" "$pkg"
        return $?
        ;;
      skip)
        return 1
        ;;
    esac
  fi

  for rel in "${migrated_paths[@]}"; do rm -- "$HOME/$rel"; done
  for rel in "${legacy_shell_paths[@]}"; do rm -- "$HOME/$rel"; done
  for rel in "${retired_paths[@]}"; do rm -- "$HOME/$rel" || return 1; done
  if stow "${stow_args[@]}" --dir="$dir" --target="$HOME" "$@" "$pkg"; then
    if [[ ${#migrated_paths[@]} -gt 0 ]]; then
      ok "migrated NOX peripheral links to the shared Omarchy layer"
    fi
    if [[ ${#legacy_shell_paths[@]} -gt 0 ]]; then
      ok "migrated Omarchy shell config link to the host profile"
    fi
    if [[ ${#retired_paths[@]} -gt 0 ]]; then
      ok "retired obsolete links from $layer/$pkg"
    fi
    return 0
  fi
  return 1
}

# stow_layer <layer-dir-name> [extra stow args...]
# Applies a single layer directory into $HOME using GNU stow.
stow_layer() {
  local layer="$1"; shift || true
  local dir="$DOTFILES_DIR/stow/$layer"
  local failed=0
  if [[ ! -d "$dir" ]]; then
    warn "layer '$layer' not found, skipping"
    return 0
  fi
  # Each immediate subdirectory of a layer is a stow package.
  local pkgs=()
  local p
  for p in "$dir"/*/; do
    [[ -d "$p" ]] && pkgs+=("$(basename "$p")")
  done
  if [[ ${#pkgs[@]} -eq 0 ]]; then
    dim "  ($layer: no packages)"
    return 0
  fi
  for p in "${pkgs[@]}"; do
    if ! stow_one_package "$layer" "$p" "$@"; then
      failed=1
      warn "skipped or failed stow package: $layer/$p"
    fi
  done
  return "$failed"
}

# apply_all_layers [extra stow args...]
# Applies every layer for this machine, in order.
apply_all_layers() {
  local layer failed=0 stow_profile
  local stow_policy="" stow_backup_base
  stow_backup_base="${DOTFILES_BACKUP_DIR:-$HOME/.dotfiles-backup/$(date +%Y-%m-%d-%H%M%S)-$$}"
  require_stow || return 1
  stow_profile="$(active_profile)"
  while read -r layer; do
    [[ -z "$layer" ]] && continue
    info "stow layer: $layer"
    if ! stow_layer "$layer" "$@"; then
      failed=1
    fi
  done < <(DOTFILES_PROFILE="$stow_profile" resolve_layers)
  return "$failed"
}
