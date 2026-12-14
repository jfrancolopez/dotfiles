# Omarchy 4 Migration Audit

This is the parity checklist for upgrading repo-managed Omarchy machines from
the legacy Hyprland `.conf` stack to Omarchy 4's Lua configuration.

## Active Configuration

Omarchy 4 loads these files after its defaults:

```text
stow/os-omarchy/hyprland/.config/hypr/bindings.lua
stow/os-omarchy/hyprland/.config/hypr/looknfeel.lua
stow/os-omarchy/hyprland/.config/hypr/autostart.lua
stow/profile-<hostname>-omarchy/hyprland/.config/hypr/monitors.lua
stow/profile-<hostname>-omarchy/hyprland/.config/hypr/input.lua
stow/profile-<hostname>-omarchy/hyprland/.config/hypr/profile.lua
```

The old `.conf` files remain only while a machine is still on pre-4 Omarchy.
They are not active on Omarchy 4.

## Shared Parity

| Area | Migrated behavior |
|---|---|
| Window gaps | Inner `3`, outer `6` |
| Borders | Size `2`, green active, muted inactive |
| Rounding | `8` |
| Dim/shadow/blur | Old values ported exactly |
| Animations | Old curves, speeds, and styles ported exactly |
| Terminal | Ghostty through `omarchy-launch-terminal` |
| Command shortcuts | Select/copy/paste/close/quit restored with terminal-aware actions |
| Workspaces | Old Ctrl-based 1-8 mapping plus repaired Omarchy numeric defaults |
| Quick surfaces | Quake, notes, and todo use Omarchy 4 Lua dispatcher expressions |
| Display panel | Scale and terminal text changes persist through Stow-safe wrappers |

The old Fornax monitor scale was `0.85`; the current intentional value is `1.6`
because it was selected in the Omarchy 4 Display panel. Gap values did not
change, although display scale changes their perceived physical size.

## Profile Parity

Both Fornax and Nox declare:

- VRR enabled (`misc.vrr = 1`).
- Explicit tap-to-click and the previous touchpad settings.
- Display-panel-compatible monitor variables.

Fornax additionally keeps `altwin:swap_alt_win`; physical Alt acts as logical
Super and physical Super acts as logical Alt.
FORNAX also retains its balanced-at-login and OLED/Hypridle policy. NOX uses
Omarchy's native power controls, idle and locking.

## Package Requirement

`hypridle` is declared only for FORNAX in
`packages/profile-fornax-omarchy/pacman.txt`.

## NOX: native files and personal overlays

`packages/profile-nox-omarchy/stow-keep-local.txt` lists paths that Stow
leaves with the local Omarchy installation. The shell bar config is managed
per profile in `stow/profile-<hostname>-omarchy/omarchy/`, so its clock,
launcher, and enabled plugins are reproducible. For a fresh NOX setup, after
applying dotfiles, load the personal Lua modules once from the regular user
file `~/.config/hypr/hyprland.lua`. Add these lines after the native user
modules and before `require("default.hypr.toggles")`:

```lua
require("default.hypr.require_optional").module("hypr.dotfiles.bindings")
require("default.hypr.require_optional").module("hypr.dotfiles.looknfeel")
require("default.hypr.require_optional").module("hypr.dotfiles.autostart")
```

Check the result with `hyprctl reload` and `hyprctl configerrors`.
`dotfiles update --dry-run` is the compact plan; add `--verbose` to list links.
Use `dotfiles update --local` to install and apply from a checkout with
uncommitted changes, without pulling. The shared **Peripheral services**
button beside the clock starts Lan Mouse and KDE Connect on demand; both
remain stopped and do not autostart until selected. Its popup uses on/off
switches and lists the services configured in
`~/.config/omarchy/peripheral-services.json`. In Ghostty, keep the native theme
and include `~/.config/ghostty/personal-keybindings.conf` from the local Ghostty
config.

## Verification

```bash
dotfiles update
hyprctl reload
hyprctl configerrors
scripts/validate-profiles.sh
powerprofilesctl get
hyprctl getoption misc:vrr
hyprctl getoption general:gaps_in
hyprctl getoption general:gaps_out
hyprctl getoption decoration:rounding
pgrep -a hypridle
omarchy-quake toggle
omarchy-notes toggle
omarchy-todo toggle
```

Bindings must show symbolic keys, not blank `code:N` registrations:

```bash
hyprctl binds -j | jq -r '.[] | select(.description != null) | [.key,.keycode,.description] | @tsv'
```

After Nox is upgraded and this checklist passes there, remove the legacy shared
and profile `.conf` compatibility trees.
