# KVM Sharing (Lan Mouse)

Share one keyboard and mouse between the Omarchy machines and the Mac with
[Lan Mouse](https://github.com/feschber/lan-mouse). The Omarchy machine is the
primary seat: move the cursor off its screen edge and it controls the Mac.
Sharing is peer-to-peer, so the reverse direction also works from the Mac once
fingerprints are authorized in both directions.

## Why Lan Mouse

- It is the only tool that works with Hyprland as the sending side today.
  Deskflow/Synergy/Input Leap need the `InputCapture` portal, which
  `xdg-desktop-portal-hyprland` has still not merged; Lan Mouse captures with
  the `wlr-layer-shell` protocol instead, no portal needed.
- Native macOS backends for both directions since v0.11.0, replacing the old
  waynergy + Synergy 1 setup and its raw keycode remapping.
- All traffic is DTLS-encrypted with per-machine TLS certificates; peers are
  authorized by certificate fingerprint (no open input port).
- A private TOML config per machine; the profile provides an example.

## Where Things Live

| Piece | Path |
| --- | --- |
| Peer config (per machine) | `~/.config/lan-mouse/config.toml` (private; copy the profile's `.example` on a new machine) |
| Omarchy user service | `stow/os-omarchy/lan-mouse/.config/systemd/user/lan-mouse.service` |
| macOS LaunchAgent | `stow/os-macos/launchagents/.../com.dotfiles.lanmouse.plist` |
| Omarchy binary (dotfiles-pinned) | `~/.local/share/dotfiles/bin/lan-mouse` |
| macOS app (dotfiles-pinned) | `/Applications/Lan Mouse.app` |
| Version pin + checksums | `scripts/dotfiles` (`_LANMOUSE_VERSION`, `_LANMOUSE_SHA256_*`) |
| TLS cert + key (never in Git) | `~/.config/lan-mouse/lan-mouse.pem` |

The binary is installed from the pinned, checksummed upstream release on
EVERY platform — deliberately not pacman/brew. Omarchy's package snapshot has
shipped 0.10.x, which predates the DTLS protocol and the `daemon` subcommand
and cannot talk to 0.11+ peers; pinning one version in the repo guarantees
all peers speak the same protocol. If a pacman `lan-mouse` is installed,
remove it so the stale GUI cannot shadow the pinned one:
`sudo pacman -Rns lan-mouse`.

`dotfiles update` installs the pinned binary/app and service unit. On Omarchy,
Lan Mouse stays stopped and does not autostart; use the **Peripheral services**
bar widget to start it when needed. Incoming connections may require the ufw
rule documented below. macOS continues to use its managed LaunchAgent.

Click the laptop icon beside the clock. Turn on **Lan Mouse** or **KDE
Connect**, then click **Open GUI** beside that service. The button is disabled
while the service is off. If an older menu still shows only switches after
an update, run `omarchy restart shell` once.

## Pairing A New Machine

Fingerprints authorize who may send input to a machine. Keep the private key
in `~/.config/lan-mouse/lan-mouse.pem` and peer settings in each machine's
private `~/.config/lan-mouse/config.toml`. Never copy the PEM between peers.

1. Run `dotfiles update` on the machine, then start Lan Mouse from the
   **Peripheral services** widget; the daemon generates its certificate on
   first start.
2. Read the fingerprint from the `KVM sharing` section of `dotfiles doctor`
   (or: `openssl x509 -in ~/.config/lan-mouse/lan-mouse.pem -noout
   -fingerprint -sha256 | sed 's/^.*=//' | tr 'A-F' 'a-f'`).
3. Verify the sender's fingerprint directly on the sender. Add it to
   `[authorized_fingerprints]` in the receiving machine's private config.

### Any Omarchy receiver

Start Lan Mouse and open its GUI from **Peripheral services**. Authorize
the verified sender fingerprint locally, using its short hostname as the
label. For two-way control also add a client with that hostname, select
its screen edge and activate it. Save the config. On each receiver run:

```bash
dotfiles lanmouse peer HOST
```

Replace `HOST` with the other computer's short hostname. Verify the proposed
address on that computer with `ip -4 -brief addr`, then run the printed
`--apply` command. If discovery fails use
`~/dotfiles/scripts/lan-mouse-peer HOST --apply IPV4` with the verified
address. This allows UDP 4242 from that IP on the directly connected LAN
interface. For a matching outbound client it also backs up the private
config and replaces that client's IP list (including any extra addresses).
Repeat after a DHCP or interface change; remove obsolete rules with
`sudo ufw status numbered` and `sudo ufw delete NUMBER`.

The helper never grants fingerprint trust or uploads pairing data. Only
Lan Mouse is required for input sharing. A shared checkout cannot establish
machine identity. After a reinstall, restore the private files locally
or pair again and remove the old fingerprint.

## lux and nox

NOX sits to the left of Lux. Before starting Lan Mouse on a rebuilt Lux,
restore Lux's `lan-mouse.pem` and `config.toml` from private backups into
`~/.config/lan-mouse/` (the recovery pack only includes the PEM). If already paired,
skip to the address check below. For a new pairing on Lux:

```bash
cd ~/.config/lan-mouse
cp -n config.toml.example config.toml
```

Start Lan Mouse on both machines and obtain the fingerprints as above.
Use `ip -4 -brief addr` to identify reachable LAN or Tailscale addresses.

- On lux, uncomment the nox authorization and replace the placeholder with
  the verified nox fingerprint.
- On nox, add `"LUX_SHA256_FINGERPRINT" = "lux"` with the verified fingerprint
  inside the existing `[authorized_fingerprints]` table. Append this new
  client once, replacing `LUX_IP`:

```toml
[[clients]]
hostname = "lux"
position = "right"
activate_on_startup = true
ips = ["LUX_IP"]
port = 4242
```

**Restoring a known address:** If each private config already has one
verified LAN IPv4 address for the other laptop, run on each laptop:

```bash
dotfiles lanmouse firewall --dry-run
dotfiles lanmouse firewall
```

Verify the displayed IP on the peer before confirming. This restores only
the persistent, interface-specific UDP 4242 rule, without changing client
settings or starting Lan Mouse. It requires UFW and Python 3.11+. Reboots
preserve the rule. Repeat after a firewall reset or reinstall. Keep private
configs, certificates and UFW exports out of Git. If the address changed
or is missing, use discovery below instead.

**Address check:** Start or restart Lan Mouse on both machines from the
widget. Follow [the receiver steps](#any-omarchy-receiver) using
`~/dotfiles/scripts/lan-mouse-peer nox` on Lux and
`~/dotfiles/scripts/lan-mouse-peer lux` on NOX. Reserve both LAN addresses
on the router to avoid changes.
Test crossing the left edge of Lux and returning via the right edge of NOX. Press left Ctrl,
Shift, Super and Alt together to release capture.

## Moving Between Sites

lan-mouse resolves hostnames with its own DNS client, which cannot do mDNS
(`.local`) lookups (upstream issue #234), so the `ips` list is what actually
connects — it tries every entry, and unreachable ones are only a retried
warning. Two strategies, combinable:

- Per site: append the peer's LAN IP to `ips` in the private config
  (mac: `ipconfig getifaddr en0`; Omarchy: `ip -4 -brief addr`).
- Once: add each machine's Tailscale IP (`100.x.y.z`) — stable everywhere,
  no per-site edits. Preferred as soon as Tailscale runs on the Mac again
  (backlog task 33).

## macOS Notes

- One-time grant: System Settings -> Privacy & Security -> Accessibility ->
  enable `lan-mouse`, then `launchctl kickstart -k
  gui/$(id -u)/com.dotfiles.lanmouse`. `dotfiles update`/`doctor` warn while
  the grant is missing.
- Logs: `~/Library/Logs/dotfiles/lanmouse.{out,err}.log`.
- With the pinned Lan Mouse v0.11.0, Linux-to-Mac scrolling is source-filtered
  by the stowed Hammerspoon config. Its defaults (`remoteScrollScale = 4`,
  `remoteVerticalReversed = true`) scale and reverse only CGEvents posted by
  the local `lan-mouse` process; the Mac's physical mouse and trackpad are
  untouched. Tune these values in
  `stow/os-macos/hammerspoon/.hammerspoon/init.lua`, then reload Hammerspoon.
  On macOS 27, grant Hammerspoon access under Privacy & Security -> Device
  Control and Data Access (formerly Accessibility). LinearMouse is configured
  to bypass events posted by other applications so the two event taps do not
  process the same remote scroll twice.
- The bundle also ships a menu-bar GUI (open `/Applications/Lan Mouse.app`).
  Stop the managed daemon first or the port is taken:
  `launchctl bootout gui/$(id -u)/com.dotfiles.lanmouse`; re-enable with
  `dotfiles update`. The GUI writes the private config on that machine. If
  upgrading from the old Stow layout, save the old config and replace the
  link with a regular file before updating the checkout.
- Upgrades are pinned: bump `_LANMOUSE_VERSION` and ALL `_LANMOUSE_SHA256_*`
  checksums in `scripts/dotfiles`, then `dotfiles update` on every peer —
  versions must match across machines (protocol compatibility).

## Omarchy Notes

- Service: `systemctl --user status lan-mouse.service`; logs with
  `journalctl --user -u lan-mouse.service`.
- OLED protection: `dotfiles screen off --pause-lanmouse` turns the Omarchy
  display off and stops lan-mouse so remote or edge input cannot immediately
  wake the panel. Restore both with `dotfiles screen on --resume-lanmouse`.
  For long Fornax away sessions, use `dotfiles away on --pause-lanmouse` and
  return with `dotfiles away off --resume-lanmouse`.
- If UFW blocks input, replace `PEER_IP` in
  `sudo ufw allow from PEER_IP to any port 4242 proto udp`. The
  SENDING side needs no open port.
- Config changes: restart Lan Mouse with the Peripheral services widget.

## Clipboard Sync (KDE Connect)

lan-mouse is input-only: clipboard support is an unimplemented roadmap item
and the community PR for it was rejected (upstream #438), so the declared
packages include KDE Connect as the clipboard companion — TLS-encrypted,
packaged on both platforms (`kdeconnect` in Arch extra, `kde-connect` brew
cask), and it also brings file drops between peers.

On Omarchy the stowed `kdeconnectd.service` stays stopped and does not autostart
until started from the **Peripheral services** widget. Its incoming discovery
may need ufw rules for 1714:1764 tcp+udp. On macOS, `dotfiles update` runs
kdeconnectd via the `com.dotfiles.kdeconnectd` LaunchAgent and the menu-bar UI
via `com.dotfiles.kdeconnect` (the app does not reliably respawn its daemon).
macOS KDE Connect also needs the Homebrew D-Bus session bus; `dotfiles update`
loads the `org.freedesktop.dbus-session` LaunchAgent before loading KDE Connect.

One-time pairing per machine pair:

1. Run `dotfiles update` on both machines. On Omarchy, start KDE Connect from
   the **Peripheral services** widget and allow the ufw rules if needed.
2. macOS only: if the peer never appears, check System Settings -> Privacy &
   Security -> Local Network -> KDE Connect is allowed.
3. Pair from either side (macOS menu bar -> device -> Pair, or
   `kdeconnect-cli --refresh && kdeconnect-cli -a && kdeconnect-cli --pair -n
   <name>` on Omarchy) and accept on the other machine.
4. Enable the Clipboard plugin on both sides (Plugin/Device settings ->
   "Clipboard: share the clipboard between devices").

Copy on one machine, paste on the other — independent of which side lan-mouse
is currently sending input.

## Clipboard Ready Notifications

Each desktop also runs a local clipboard watcher so successful sync is visible:

- macOS: `com.dotfiles.clipboard-notify` LaunchAgent watches
  `NSPasteboard.changeCount` and sends a `Clipboard ready` notification through
  `terminal-notifier` (with an `osascript` fallback).
- Omarchy: `dotfiles-clipboard-notify.service` watches Wayland clipboard
  changes through `wl-paste --watch` and sends a `Clipboard ready` notification
  through `notify-send`.

The watcher intentionally never logs, stores, or displays clipboard contents.
It notifies on any local clipboard update, including normal local copies and
remote clipboard writes received from KDE Connect.

## Troubleshooting

- Cursor will not cross: check both daemons run, the target's
  `authorized_fingerprints` contains the sender, and the target's 4242/udp is
  reachable (`nc -uvz <host> 4242`).
- Clipboard sync broken on macOS: run `dotfiles doctor` and confirm the D-Bus
  session is loaded. If not, run `dotfiles update`. The symptom is
  `DBus session bus not found` in
  `~/Library/Logs/dotfiles/kdeconnectd.err.log`.
- No `Clipboard ready` banner: check `dotfiles status`. On Omarchy inspect
  `systemctl --user status dotfiles-clipboard-notify.service`; on macOS inspect
  `launchctl print gui/$(id -u)/com.dotfiles.clipboard-notify` and the logs in
  `~/Library/Logs/dotfiles/clipboard-notify.err.log`.
- Input stuck on the wrong machine: press the release bind
  (Left Ctrl+Shift+Meta+Alt by default, set in each config.toml).
- Wrong `position`: edit the private config (`left`/`right`/`top`/`bottom`
  are relative to the machine whose file it is), then restart Lan Mouse.
- Keys behaving oddly on the Mac side were fixed upstream (modifier handling,
  key repeat); if a layout issue appears, upgrade the pin before debugging.
- Scrolling from the Mac toward Omarchy not working (buttons fine, wheel AND
  trackpad dead): root cause is HYPRLAND, not lan-mouse — it dropped scroll
  events from virtual pointers. Fixed upstream in hyprwm/Hyprland PR #15319
  (merged 2026-07-04); no released Hyprland contains it as of v0.55.4, so it
  resolves with the next Hyprland release reaching Omarchy. Nothing to change
  in lan-mouse or this repo.
- Other macOS-side issues (modifier injection quirks, Caps Lock) are tracked
  upstream in lan-mouse #450 / PR #460; bump the pin when a release ships.
- For the pinned v0.11.0, the Hammerspoon workaround above addresses the
  reversed direction and scales the surviving remote scroll events. It cannot
  recover high-resolution `value120` deltas already discarded by Lan Mouse's
  macOS emulation backend, which can still make fine scrolling slow or uneven.
- Upstream PR [#513](https://github.com/feschber/lan-mouse/pull/513) fixes
  direction and is included in the downloadable `main-eca73b0` pre-release
  (commit `69958c6`). Do not combine that build with
  `remoteVerticalReversed = true`; the upstream build already fixes the sign.
  It does not fix high-resolution magnitude loss.
- Upstream PR [#500](https://github.com/feschber/lan-mouse/pull/500) adds a
  `value120` accumulator, including a follow-up for macOS, but remains
  unmerged and has no matching release assets. Keep the pinned v0.11.0 and its
  Hammerspoon workaround until a release with the accumulator can be installed
  consistently on every peer; do not move just one machine to a pre-release.

## Rejected Alternatives (July 2026)

- Deskflow / Synergy 3 / Input Leap: no Hyprland server support until the
  InputCapture portal lands in `xdg-desktop-portal-hyprland`; known
  cursor-stuck bugs on Wayland.
- waynergy: client-only on Wayland, needs a Synergy server on the Mac and raw
  keycode remapping (the old painful setup).
- Logitech Options+ Flow: no Linux support at all.
