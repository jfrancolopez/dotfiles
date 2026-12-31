#!/usr/bin/env bash
# PrusaSlicer rewrites its INI with private state. Only the reviewed defaults
# are Stowed; the application's writable copy must stay outside the checkout.
merge_prusaslicer_settings() {
  local keep_printer=0
  # A connected printer must keep its matching active presets.
  if grep -Eq '^physical_printer[[:space:]]*=[[:space:]]*[^[:space:]]' "$2"; then keep_printer=1; fi
  awk -v keep_printer="$keep_printer" '
    function flush(s, i,k) {
      for (i=1; i<=count[s]; i++) {
        k=keys[s,i]
        if (!seen[s,k]) print setting[s,k]
      }
    }
    FNR==1 { section="" }
    /^\[/ {
      if (FILENAME==ARGV[1]) sections[++n]=$0
      else { flush(section); present[$0]=1; print }
      section=$0
      next
    }
    /^[^#;][^=]*=/ {
      key=$0
      sub(/[ \t]*=.*/, "", key)
      if (FILENAME==ARGV[1]) {
        if (key!="version" && !(keep_printer && section=="[presets]")) {
          keys[section,++count[section]]=key
          setting[section,key]=$0
        }
        next
      }
      if ((section,key) in setting) {
        seen[section,key]=1
        $0=setting[section,key]
      }
    }
    FILENAME!=ARGV[1] { print }
    END {
      flush(section)
      for (j=1; j<=n; j++) if (!present[sections[j]]) {
        print ""
        print sections[j]
        flush(sections[j])
      }
    }
  ' "$1" "$2"
}

restore_prusaslicer_settings() (
  umask 077
  local dry=$1 dir="${XDG_CONFIG_HOME:-$HOME/.config}/PrusaSlicer"
  local seed="$HOME/.config/dotfiles/prusaslicer/PrusaSlicer.ini"
  local target="$dir/PrusaSlicer.ini" marker="$dir/.dotfiles-settings" hash tmp backup name
  local bundled=${2:-/usr/share/PrusaSlicer/profiles}
  case "$(active_profile)" in
    profile-nox-omarchy|profile-lux-omarchy) ;;
    *) return 0 ;;
  esac
  command -v prusa-slicer >/dev/null || return 0
  [[ -f $seed && $dry == 0 ]] || return 0
  hash=$(sha256sum < "$seed") || return 1
  if [[ -f $target && -f $marker && $(<"$marker") == "$hash" ]]; then return 0; fi
  if [[ -L $target || -L $marker || -L $dir || -L $dir/vendor || ( -e $target && ! -f $target ) ]]; then
    warn "PrusaSlicer: skipping linked profile files"; return 0
  fi
  if pgrep -u "$UID" -x prusa-slicer >/dev/null; then
    warn "Quit PrusaSlicer and run dotfiles apply to restore settings"; return 0
  fi
  mkdir -p "$dir" || return 1
  tmp=$(mktemp "$dir/.settings.XXXXXXXX") || return 1
  trap 'rm -f "$tmp"' EXIT
  if [[ -s $target ]]; then
    merge_prusaslicer_settings "$seed" "$target" > "$tmp" || return 1
    if ! cmp -s "$tmp" "$target"; then
      if ! have_tty || ! DOTFILES_ASSUME_YES=0 confirm "Back up PrusaSlicer and merge Expert mode, printer and filament settings (MK3 / Generic PETG)?"; then
        warn "PrusaSlicer settings unchanged"; return 0
      fi
      mkdir -p "$HOME/.dotfiles-backup" || return 1
      backup=$(mktemp -d "$HOME/.dotfiles-backup/prusaslicer.XXXXXXXX") || return 1
      cp "$target" "$backup/" || return 1
      info "PrusaSlicer backup: $backup"
    fi
  else
    cp "$seed" "$tmp" || return 1
  fi
  mkdir -p "$dir/vendor" || return 1
  for name in {Creality,PrusaResearch,Templates}.{ini,idx}; do
    [[ -e $dir/vendor/$name || -L $dir/vendor/$name ]] && continue
    cp --no-clobber "$bundled/$name" "$dir/vendor/" || return 1
  done
  if ! cmp -s "$tmp" "$target"; then
    mv -T "$tmp" "$target" || return 1
  fi
  printf '%s\n' "$hash" > "$marker" || return 1
  ok "PrusaSlicer settings ready"
)
