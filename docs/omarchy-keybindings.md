# macOS-like Omarchy keybindings

This repo applies these bindings from the shared Omarchy stow layer, so they
apply to Omarchy desktops such as FORNAX and NOX. Debian/Ubuntu server profiles
and macOS profiles do not load this layer.

## Managed file

```text
stow/os-omarchy/hyprland/.config/hypr/dotfiles/bindings.lua
stow/profile-lux-omarchy/hyprland/.config/hypr/profile.lua
stow/profile-fornax-omarchy/hyprland/.config/hypr/input.lua
stow/profile-nox-omarchy/hyprland/.config/hypr/dotfiles/nox-input.lua
```

On Fornax, only the built-in
`ite-tech.-inc.-ite-device(8258)-keyboard` swaps Alt and Super with
`altwin:swap_alt_win`; external keyboards retain their normal modifier
positions. On the built-in keyboard, physical Alt acts as Hyprland `SUPER` and
physical Super/Windows acts as Hyprland `ALT`. Important Command-style
shortcuts are bound to both logical `SUPER` and logical `ALT` where practical,
so either physical key works for copy/paste.
NOX applies the same swap only to its built-in `at-translated-set-2-keyboard`;
external and virtual keyboards keep Omarchy's normal mapping. Do not make this
a global `input.kb_options` override: Hyprland's virtual keyboard forwards
shortcuts such as Super+A, and swapping that device can break terminal
shortcuts.

Omarchy 4 Lua bindings must use symbolic keys such as `1`, `grave`, `equal`,
and `minus`. In Omarchy 4.0.0, `code:N` entries register with a blank key and
appear in `hyprctl binds` without ever matching a physical key event.

On Lux only the Type Cover swaps Alt and Super. `Alt+B` opens the default
browser (Zen after bootstrap), except on NOX where it opens Brave.
`Alt+Shift+B` opens Firefox.

## NOX local configuration

`packages/profile-nox-omarchy/stow-keep-local.txt` preserves the native Lua
entry points. On a fresh NOX, add these once to the local
`~/.config/hypr/hyprland.lua` after the user modules and before
`require("default.hypr.toggles")`:

```lua
require("default.hypr.require_optional").module("hypr.dotfiles.bindings")
require("default.hypr.require_optional").module("hypr.dotfiles.looknfeel")
require("default.hypr.require_optional").module("hypr.dotfiles.autostart")
```

Run `hyprctl reload` and check `hyprctl configerrors`. For Ghostty,
include `personal-keybindings.conf` in the native Ghostty config.

## Focus movement

| Keys | Action |
|---|---|
| `Ctrl+H` | Focus tiled window left |
| `Ctrl+J` | Focus tiled window down |
| `Ctrl+K` | Focus tiled window up |
| `Ctrl+L` | Focus tiled window right |

The direct Omarchy focus bindings are intentionally disabled:

| Disabled keys | Former action |
|---|---|
| `Super+Left` | Focus tiled window left |
| `Super+Right` | Focus tiled window right |
| `Super+Up` | Focus tiled window up |
| `Super+Down` | Focus tiled window down |

Workspace switching, monitor movement, grouped-window movement, and mouse window
movement are not disabled by this override.

## Workspace Switching

Workspaces 1-9 use plain `Ctrl`, with per-monitor workspace slots preserved.
On Fornax, the older `Ctrl+Super`/`Ctrl+Alt` aliases for workspaces 5-8 are
also retained.
Plain `Super+0..9` workspace switching is intentionally disabled.

| Keys | Action |
|---|---|
| `Ctrl+1` | Workspace 1 |
| `Ctrl+2` | Workspace 2 |
| `Ctrl+3` | Workspace 3 |
| `Ctrl+4` | Workspace 4 |
| `Ctrl+5` | Workspace 5 |
| `Ctrl+6` | Workspace 6 |
| `Ctrl+7` | Workspace 7 |
| `Ctrl+8` | Workspace 8 |
| `Ctrl+9` | Workspace 9 |
| `Ctrl+Super+1` / `Ctrl+Alt+1` | Workspace 5 |
| `Ctrl+Super+2` / `Ctrl+Alt+2` | Workspace 6 |
| `Ctrl+Super+3` / `Ctrl+Alt+3` | Workspace 7 |
| `Ctrl+Super+4` / `Ctrl+Alt+4` | Workspace 8 |

The Shift variants move the focused window and follow it:

| Keys | Action |
|---|---|
| `Ctrl+Shift+1` | Move window to workspace 1 |
| `Ctrl+Shift+2` | Move window to workspace 2 |
| `Ctrl+Shift+3` | Move window to workspace 3 |
| `Ctrl+Shift+4` | Move window to workspace 4 |
| `Ctrl+Shift+5` | Move window to workspace 5 |
| `Ctrl+Shift+6` | Move window to workspace 6 |
| `Ctrl+Shift+7` | Move window to workspace 7 |
| `Ctrl+Shift+8` | Move window to workspace 8 |
| `Ctrl+Shift+9` | Move window to workspace 9 |
| `Ctrl+Super+Shift+1` / `Ctrl+Alt+Shift+1` | Move window to workspace 5 |
| `Ctrl+Super+Shift+2` / `Ctrl+Alt+Shift+2` | Move window to workspace 6 |
| `Ctrl+Super+Shift+3` / `Ctrl+Alt+Shift+3` | Move window to workspace 7 |
| `Ctrl+Super+Shift+4` / `Ctrl+Alt+Shift+4` | Move window to workspace 8 |

## Command-Style Shortcuts

| Keys | Action |
|---|---|
| `Super+A` / `Alt+A` | Terminal-aware select all |
| `Super+C` / `Alt+C` | Omarchy universal copy / swapped-modifier alias |
| `Super+V` / `Alt+V` | Omarchy universal paste / swapped-modifier alias |
| `Super+W` / `Alt+W` | Passed to the focused application (browser/app tab close) |
| `Super+Q` / `Alt+Q` | Close the focused window with Hyprland's native global dispatcher |
| `Super+Shift+Escape` | Reset the input stack (cancel dictation, clear submaps, restart Fcitx5) |
| `Ctrl+Super+Q` | Lock the screen, matching macOS Control+Command+Q |
| `Ctrl+W` | Passed to the focused application (including Windows RDP) |
| `Ctrl+Shift+W` | Fallback close for the focused window or application tab |
| `Super+Shift+V` / `Alt+Shift+V` | Clipboard manager |
| `Super+Return` / `Alt+Return` | Default terminal via `omarchy-launch-terminal` |
| `Super+Backspace` in Files | Move selected files to Folio Trash (same as `Delete`) |
| `Super+Backspace` elsewhere | Toggle Omarchy window transparency |

Ghostty is the default terminal through both `$TERMINAL=ghostty` and
`~/.config/xdg-terminals.list`.

`Super+Q` and `Alt+Q` are compositor-level bindings, not app-specific scripts.
They use Hyprland's native close dispatcher, so the shortcut does not depend on
window classes, application protocols, or shell helpers.

## Window resize

| Keys | Action |
|---|---|
| `Ctrl+equal` / `Ctrl+plus` | Grow the focused tiled window |
| `Ctrl+minus` | Shrink the focused tiled window |

`plus` is usually `Shift+equal`, so both `Ctrl+equal` and `Ctrl+Shift+equal`
are bound. The Lua implementation detects the adjacent horizontal or vertical
split and reverses the delta when needed, so plus/minus keep the same meaning
for the left/right and top/bottom windows.

The old Omarchy resize bindings are intentionally disabled so `Super+plus/minus`
is not consumed by window resizing:

| Disabled keys | Former action |
|---|---|
| `Super+minus` | Omarchy horizontal resize |
| `Super+equal` | Omarchy horizontal resize |
| `Super+Shift+minus` | Omarchy vertical resize |
| `Super+Shift+equal` | Omarchy vertical resize |

## Font and text zoom

`Super+plus/minus` is intentionally not implemented as global font/text zoom.
Hyprland can resize windows globally, but text zoom is app-specific. The
Omarchy compositor cursor zoom binding (`Super+Ctrl+Z`) is intentionally
disabled here, while terminal font settings and theme/font commands remain
available.

This repo does not use `wtype`, `ydotool`, or other global key injection hacks
to fake browser or terminal zoom. Add app-specific native bindings later only
where the app supports them cleanly.

## Known conflicts

Hyprland global bindings intercept keys before applications receive them.

| Binding | Conflict |
|---|---|
| `Ctrl+plus/minus` | Browser and many app zoom shortcuts |
| `Ctrl+H/J/K/L` | Terminal, shell, tmux, editor, and readline commands, especially `Ctrl+L` clear-screen |

These conflicts are intentional tradeoffs for macOS-like tiling muscle memory.
If an app needs the original keys, remove or change the binding in the managed
file above and reload Hyprland.

## Reload and verify

```bash
cd ~/dotfiles
dotfiles apply
hyprctl reload
hyprctl configerrors
hyprctl binds -j | jq -r '.[] | select((.description // "") | test("Workspace|Quake|Copy|Paste|Select all|Terminal")) | [.modmask,.key,.keycode,.description] | @tsv'
```

Custom entries must show a non-empty symbolic key. A description with both an
empty `key` and `keycode=0` is registered metadata, not a working shortcut.
