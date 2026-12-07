# lamac macOS Software Inventory

Snapshot collected 2026-12-07 from the personal Mac (`lamac`, Apple silicon,
macOS 27.2.1). This is a rebuild aid, not a lockfile: app versions will change,
licenses/accounts remain with their vendors, and Homebrew dependencies are
resolved at reinstall time.

Snapshot totals: 68 discovered app bundles, 93 Homebrew Caskroom tokens, 106
Homebrew formula leaves, 21 additional directly requested formulae, 5 apps in
`mas list`, and 44 non-Apple installer receipts (many are components of the
apps above).

## Rebuild the Dotfiles Baseline

The managed layers are `global` -> `os-macos` -> `profile-lamac-macos`. The
package declarations are the source of truth for the baseline:

- [`packages/global/brew.txt`](../packages/global/brew.txt)
- [`packages/os-macos/brew.txt`](../packages/os-macos/brew.txt)
- [`packages/os-macos/cask.txt`](../packages/os-macos/cask.txt)
- [`packages/os-macos/mas.txt`](../packages/os-macos/mas.txt)
- [`packages/profile-lamac-macos/brew.txt`](../packages/profile-lamac-macos/brew.txt)
- [`packages/profile-lamac-macos/cask.txt`](../packages/profile-lamac-macos/cask.txt)
- Machine configuration: [`docs/macos-personal.md`](macos-personal.md)

On a clean Mac, install Homebrew from <https://brew.sh>, then use the tested
first-time setup in [`docs/macos-first-time-setup.md`](macos-first-time-setup.md).
In brief:

```bash
git clone https://github.com/jfrancolopez/dotfiles.git ~/dotfiles
cd ~/dotfiles
./scripts/bootstrap.sh
```

Set the machine name to `lamac` if necessary, then:

```bash
hostname -s
dotfiles status
dotfiles doctor
```

The current baseline installs Homebrew formulae/casks and Mac App Store apps
declared in the files above. It does not restore app accounts, browser profiles,
license activations, or app-owned data. Private SSH/age keys and credentials are
not in Git: restore them from the encrypted recovery pack and Vaultwarden, as
documented in [`docs/recovery-pack.md`](recovery-pack.md).

## Reset Readiness Check

`dotfiles status` reports a clean Stow dry-run and running Hammerspoon,
LinearMouse, Lan Mouse, KDE Connect, clipboard notification, AeroSpace,
Rectangle, and Raycast services. `dotfiles doctor` was also run. At this
snapshot it reports:

| Item | Current result | Rebuild note |
| --- | --- | --- |
| Stow/config links | Clean | Shared and `lamac` layers resolve without conflicts. |
| `duti` formula | Installed during this audit (`1.5.4_1`) | Declared in `packages/os-macos/brew.txt`; the missing-package drift is resolved. |
| Tailscale system daemon | Running and matches Homebrew formula | Repaired during this audit using the current Homebrew `tailscaled`; `tailscale status` confirms the tailnet is connected. |
| `ladomum.com` resolver | Installed and matches stowed source | Repaired during this audit; `/etc/resolver/ladomum.com` now points at `100.121.26.52`. |
| Just Press Record | Not currently installed | Declared in `mas.txt`; reinstall after signing in to the purchasing App Store account. |
| App Store | Signed-in status not sufficient for every purchase | App Store ownership must be restored manually; `mas` cannot install iOS-only apps. |
| Homebrew cask listing | Blocked by one untrusted tap entry | `brew list --cask --versions` currently refuses to enumerate because `macos-fuse-t/cask/fuse-t-sshfs` is untrusted. This inventory uses `/opt/homebrew/Caskroom` receipts plus app-bundle discovery; it does not automatically trust that tap. |

`dotfiles doctor` also notes the GitHub remote is HTTPS. If desired, configure
SSH after reset with `dotfiles git setup-ssh`.

### Before Erasing This Mac

- Confirm the dotfiles branch is pushed and `git status --short --branch` has
  no desired changes left behind.
- Run `dotfiles recovery status`, then `dotfiles recovery send`; verify the
  newest encrypted recovery archive is stored off this Mac.
- Keep the AGE identity (`~/.config/age/recovery.txt`) separately backed up.
  It is deliberately not inside the encrypted recovery archive.
- Make sure Vaultwarden access, App Store ownership, and any work/vendor
  sign-ins needed for reinstall are available from another device.
- Check that any data owned by browsers, notes, mail, Photos, music, games,
  virtual machines, Autodesk, and Parallels is synced or separately exported.

## Installed Application Bundles

These are the 68 app bundles System Profiler found under
`/Applications` and `~/Applications`. App versions below are the versions
reported by the bundle at snapshot time (not necessarily the older version in a
Homebrew cask receipt). “Dotfiles” identifies the rebuild source, not whether
the app currently has a running process.

| App (version) | Purpose | Dotfiles/source | Reinstall / download |
| --- | --- | --- | --- |
| Raycast (2.15.1.0) | Launcher, search, and productivity actions. | Baseline cask | `brew install --cask raycast` · [site](https://www.raycast.com/) |
| ChatGPT (26.1123.101703) | OpenAI desktop client. | Baseline cask | `brew install --cask chatgpt` · [site](https://chatgpt.com/) |
| Gemini (1.153.4.1690) | Google Gemini web-app bundle. | Manual/web app | `open https://gemini.google.com/` |
| Rocket Typist (3.5.1) | Text expansion and snippets. | Baseline cask | `brew install --cask rocket-typist` · [site](https://www.rockettypist.com/) |
| Logi Options+ (3.0.1033036) | Logitech mouse/keyboard configuration. | Baseline cask | `brew install --cask 'logi-options+'` · [site](https://www.logitech.com/software/logi-options-plus.html) |
| OneDrive (26.213.1101) | Microsoft cloud file sync. | Manual installer | `open https://www.microsoft.com/microsoft-365/onedrive/download` |
| UPDF (3.0.1) | PDF reader/editor. | Baseline cask | `brew install --cask updf` · [site](https://updf.com/) |
| Shottr (1.10.0) | Screenshot capture and annotation. | Baseline cask | `brew install --cask shottr` · [site](https://shottr.cc/) |
| Notion (7.46.0) | Notes, docs, and team workspace. | Baseline cask | `brew install --cask notion` · [site](https://www.notion.so/desktop) |
| Brainwave Studio (1.5) | Binaural audio/focus app. | App Store receipt; not in current `mas list` | `mas install 548229245` · [App Store](https://apps.apple.com/us/app/brainwave-studio/id548229245) |
| Microsoft Excel (16.115.3) | Spreadsheet. | Manual Microsoft 365 install; cask receipt also exists | `brew install --cask microsoft-office` or [Microsoft 365](https://www.microsoft.com/microsoft-365/) |
| Microsoft Outlook (16.115.3) | Email and calendar. | Manual Microsoft 365 install; cask receipt also exists | `brew install --cask microsoft-office` or [Microsoft 365](https://www.microsoft.com/microsoft-365/) |
| Microsoft PowerPoint (16.115.3) | Presentations. | Manual Microsoft 365 install; cask receipt also exists | `brew install --cask microsoft-office` or [Microsoft 365](https://www.microsoft.com/microsoft-365/) |
| Microsoft Word (16.115.3) | Word processing. | Manual Microsoft 365 install; cask receipt also exists | `brew install --cask microsoft-office` or [Microsoft 365](https://www.microsoft.com/microsoft-365/) |
| Hammerspoon (1.1.1) | macOS automation; source-aware Lan Mouse scroll transform. | Baseline cask + stowed config | `brew install --cask hammerspoon` · config: `stow/os-macos/hammerspoon/` |
| Google Drive (134.0) | Google Drive sync and creates desktop web-app shortcuts. | Manual Google installer | `open https://www.google.com/drive/download/` |
| Google Docs (134.0) | Google Docs shortcut created by Google Drive/Chrome. | Generated app shortcut | Reinstall Google Drive, then sign in; [Docs](https://docs.google.com/) |
| Google Sheets (134.0) | Google Sheets shortcut created by Google Drive/Chrome. | Generated app shortcut | Reinstall Google Drive, then sign in; [Sheets](https://sheets.google.com/) |
| Google Slides (134.0) | Google Slides shortcut created by Google Drive/Chrome. | Generated app shortcut | Reinstall Google Drive, then sign in; [Slides](https://slides.google.com/) |
| balenaEtcher (2.1.9) | Writes OS images to USB/SD media. | Baseline cask | `brew install --cask balenaetcher` · [site](https://etcher.balena.io/) |
| ScreenConnect Client (23.7) | ConnectWise remote support client; likely organization-specific. | Manual/organization-managed | Obtain the client link from the support organization; [ConnectWise Control](https://www.connectwise.com/platform/unified-management/control) |
| Jiggler (1.10) | Keeps the Mac awake by simulating activity. | Baseline cask | `brew install --cask jiggler` · [site](https://www.sticksoftware.com/software/Jiggler.html) |
| Firefox (161.0.1) | Mozilla web browser. | Baseline cask | `brew install --cask firefox` · [site](https://www.mozilla.org/firefox/) |
| AppCleaner (3.7.0) | App uninstaller and leftover-file cleanup. | Baseline cask | `brew install --cask appcleaner` · [site](https://freemacsoft.net/appcleaner/) |
| VLC (3.0.24) | Video/audio player. | Baseline cask | `brew install --cask vlc` · [site](https://www.videolan.org/vlc/) |
| AeroSpace (0.21.3-Beta) | Tiling window manager. | Baseline cask + stowed config | `brew install --cask nikitabobko/tap/aerospace` · config: `stow/os-macos/aerospace/` |
| The Unarchiver (4.3.9) | GUI archive extractor. | Extra cask receipt | `brew install --cask the-unarchiver` · [site](https://theunarchiver.com/) |
| qBittorrent (5.2.3) | BitTorrent client. | Baseline cask | `brew install --cask qbittorrent` · [site](https://www.qbittorrent.org/) |
| Network Radar (3.2.2) | Network discovery and diagnostics. | Mac App Store | `mas install 507659816` · [App Store](https://apps.apple.com/us/app/network-radar/id507659816) |
| fuse-t (0.1.3) | FUSE-T file-system support. | Extra cask | `brew install --cask fuse-t` · [project](https://github.com/macos-fuse-t/fuse-t) |
| ImageOptim (1.9.3) | Lossless image optimization. | Baseline cask | `brew install --cask imageoptim` · [site](https://imageoptim.com/mac) |
| Raspberry Pi Imager (v2.0.12) | Flashes Raspberry Pi OS to storage. | Baseline cask | `brew install --cask raspberry-pi-imager` · [site](https://www.raspberrypi.com/software/) |
| Claude Code URL Handler (1.0) | Helper registered by Claude Code for URL/deep-link handling. | Generated helper | Reinstall Claude Code; `brew install --cask claude-code` |
| GrandPerspective (3.8.1) | Disk-usage treemap. | Baseline cask | `brew install --cask grandperspective` · [site](https://grandperspectiv.sourceforge.net/) |
| kitty (0.50.0) | GPU-accelerated terminal emulator. | Extra cask | `brew install --cask kitty` · [site](https://sw.kovidgoyal.net/kitty/) |
| DB Browser for SQLite (3.13.1) | GUI for SQLite databases. | Baseline cask | `brew install --cask db-browser-for-sqlite` · [site](https://sqlitebrowser.org/) |
| Parallels Desktop (18.3.4) | Virtual machines and Windows virtualization. | Extra cask; license required | `brew install --cask parallels@18` · [site](https://www.parallels.com/products/desktop/) |
| WiFiman (1.37.1) | Ubiquiti network utility; iOS App Store build on this Mac. | iOS App Store, not `mas` | Reinstall from App Store purchases; [WiFiman](https://apps.apple.com/us/app/wifiman/id1385561119) |
| HandBrake (1.11.2) | Video transcoder. | Baseline cask | `brew install --cask handbrake-app` · [site](https://handbrake.fr/) |
| OnyX (5.1.2) | macOS maintenance and diagnostics utility. | Baseline cask | `brew install --cask onyx` · [site](https://www.titanium-software.fr/en/onyx.html) |
| Google Chrome (157.0.8103.79) | Google web browser. | Extra cask | `brew install --cask google-chrome` · [site](https://www.google.com/chrome/) |
| PrusaSlicer (2.9.7) | 3D-print slicer. | Baseline cask | `brew install --cask prusaslicer` · [site](https://www.prusa3d.com/page/prusaslicer_424/) |
| TablePlus (27.3.2) | Database client. | Baseline cask | `brew install --cask tableplus` · [site](https://tableplus.com/) |
| iMazing (3.6.5) | iPhone/iPad device management and backups. | Baseline cask; license may be needed | `brew install --cask imazing` · [site](https://imazing.com/) |
| Transmit (5.11.7) | Panic file transfer client (SFTP/cloud). | Baseline cask; license required | `brew install --cask transmit` · [site](https://panic.com/transmit/) |
| Zen (1.25b) | Zen Browser. | Baseline cask | `brew install --cask zen` · [site](https://zen-browser.app/) |
| Eddie (2.26.2) | AirVPN client. | Baseline cask | `brew install --cask eddie` · [site](https://airvpn.org/) |
| Deskflow (1.27.0.0) | Keyboard/mouse sharing utility. | Extra cask; Lan Mouse is the configured KVM | `brew install --cask deskflow` · [site](https://deskflow.org/) |
| Lan Mouse (0.11.0) | KVM input sharing between lamac and Omarchy peers. | Script-managed pinned release/config | Run `dotfiles update`; see [`docs/kvm-sharing.md`](kvm-sharing.md) · [upstream](https://github.com/feschber/lan-mouse) |
| KDE Connect (26.8.2) | Clipboard and file sharing with paired Linux devices. | Baseline cask + LaunchAgents | `brew install --cask kde-connect` · [site](https://kdeconnect.kde.org/) |
| Reolink (8.21.12) | Reolink camera client. | Manual vendor installer | `open https://reolink.com/software-and-manual/` |
| Rectangle (2.0.4) | Window snapping and keyboard shortcuts. | Baseline cask | `brew install --cask rectangle` · [site](https://rectangleapp.com/) |
| ChatGPT Classic (1.2026.184) | Legacy OpenAI desktop client. | Baseline cask | `brew install --cask chatgpt-classic` · [site](https://chatgpt.com/) |
| Autodesk Fusion (2706.1.17) | CAD/CAM design application. | Extra Homebrew cask (`autodesk-fusion`) | `brew install --cask autodesk-fusion` · [site](https://www.autodesk.com/products/fusion-360/overview) |
| Remove Autodesk Fusion (2706.1.17) | Autodesk Fusion uninstaller helper. | Installed with Fusion | Reinstall Autodesk Fusion from the vendor. |
| Autodesk Fusion Service Utility (2706.1.17) | Fusion background/update helper. | Installed with Fusion | Reinstall Autodesk Fusion from the vendor. |
| Docker (4.99.0) | Docker Desktop GUI/engine. | Baseline cask (`docker-desktop`) | `brew install --cask docker-desktop` · [site](https://www.docker.com/products/docker-desktop/) |
| Zoom (7.1.9) | Video meetings. | Extra cask receipt | `brew install --cask zoom` · [site](https://zoom.us/download) |
| Pure Paste (1.14.6) | Clipboard cleanup/privacy utility. | Mac App Store baseline | `mas install 1611378436` · [App Store](https://apps.apple.com/us/app/pure-paste/id1611378436) |
| SourceView (3.5) | iOS App Store app installed on Mac. | iOS App Store, not `mas` | Reinstall from App Store purchases; [App Store search](https://apps.apple.com/us/search?term=SourceView) |
| Ghostty (1.4.0) | Primary terminal emulator. | Baseline cask + stowed config | `brew install --cask ghostty` · config: `stow/global/ghostty/` · [site](https://ghostty.org/) |
| HotKey (1.5) | Menu-bar shortcut utility. | Mac App Store | `mas install 975890633` · [App Store search](https://apps.apple.com/us/search?term=HotKey) |
| Vinegar (3.5.7) | Safari extension for cleaner YouTube playback. | Mac App Store baseline | `mas install 1591303229` · [App Store](https://apps.apple.com/us/app/vinegar-tube-cleaner/id1591303229) |
| Claude (7.37095.0) | Anthropic desktop assistant. | Baseline cask | `brew install --cask claude` · [site](https://claude.ai/download) |
| Dark Reader for Safari (2.2.0) | Dark-mode Safari extension. | Mac App Store baseline | `mas install 1438243180` · [App Store](https://apps.apple.com/us/app/dark-reader-for-safari/id1438243180) |
| LinearMouse (0.13.0) | Per-device mouse/trackpad behavior. | Baseline cask + stowed config | `brew install --cask linearmouse` · config: `stow/os-macos/linearmouse/` · [site](https://linearmouse.app/) |
| Microsoft Teams (26304.1206.5384.1209) | Work/team collaboration. | Extra cask receipt / Microsoft installer | `brew install --cask microsoft-teams` or [Teams](https://www.microsoft.com/microsoft-teams/download-app) |
| Superwhisper (3.3.1) | Voice dictation/transcription. | Baseline cask | `brew install --cask superwhisper` · [site](https://superwhisper.com/) |

## Additional Homebrew Caskroom Entries and Aliases

These are the remaining Caskroom tokens after matching casks to the app bundles
above; together, both tables account for all 93 recorded tokens. They include
fonts, Quick Look plugins, command-line tools, removed-app
receipts, aliases, and apps/helpers installed outside `/Applications`. Receipt
version is the last cask install version and may be stale. All are outside the
declared baseline except where marked. The command is a reinstall suggestion;
verify that you still want each extra before running it.

| Cask receipt (recorded version) | Purpose | Dotfiles | Reinstall |
| --- | --- | --- | --- |
| [`alacritty`](https://formulae.brew.sh/cask/alacritty) (0.17.0) | Secondary terminal. | Baseline | `brew install --cask alacritty` |
| [`authy`](https://formulae.brew.sh/cask/authy) (2.4.1) | Authy desktop 2FA client. | Extra | `brew install --cask authy` |
| `autodesk-fusion360` (no version recorded) | Old cask token retained as metadata; renamed to `autodesk-fusion`. | Old alias receipt | `brew install --cask autodesk-fusion` |
| [`brave-browser`](https://formulae.brew.sh/cask/brave-browser) (1.92.139.0) | Chromium-based browser; app bundle was not found. | Baseline | `brew install --cask brave-browser` |
| [`codex`](https://formulae.brew.sh/cask/codex) (0.169.0) | OpenAI coding assistant desktop app. | Baseline | `brew install --cask codex` |
| [`desktoppr`](https://formulae.brew.sh/cask/desktoppr) (0.5) | Command-line wallpaper setter. | Baseline | `brew install --cask desktoppr` |
| [`docker`](https://formulae.brew.sh/cask/docker) (4.99.0) | Alternate Docker Desktop cask receipt for the Docker app above. | Extra alias/receipt | Prefer `brew install --cask docker-desktop`. |
| [`drawio`](https://formulae.brew.sh/cask/drawio) (32.6.1) | Diagramming application. | Extra | `brew install --cask drawio` |
| `fig` (2.17.0) | Legacy terminal autocomplete tool (Fig was acquired by AWS). | Old cask receipt; no current official cask entry | Check [Amazon Q CLI](https://aws.amazon.com/q/developer/) if this was still needed. |
| `flux-markdown` (1.22.275) | Markdown writing app. | Old cask receipt; no current official cask entry | Check the app/vendor source before reinstalling. |
| [`font-0xproto`](https://formulae.brew.sh/cask/font-0xproto) (2.502) | 0xProto coding font. | Extra | `brew install --cask font-0xproto` |
| [`font-fira-code-nerd-font`](https://formulae.brew.sh/cask/font-fira-code-nerd-font) (3.5.1) | Fira Code Nerd Font. | Baseline | `brew install --cask font-fira-code-nerd-font` |
| [`font-hack-nerd-font`](https://formulae.brew.sh/cask/font-hack-nerd-font) (3.5.1) | Hack Nerd Font. | Extra | `brew install --cask font-hack-nerd-font` |
| [`font-jetbrains-mono-nerd-font`](https://formulae.brew.sh/cask/font-jetbrains-mono-nerd-font) (3.4.0) | JetBrains Mono Nerd Font. | Baseline | `brew install --cask font-jetbrains-mono-nerd-font` |
| [`font-sf-mono-nerd-font`](https://formulae.brew.sh/cask/font-sf-mono-nerd-font) (18.0d1e1.0) | SF Mono font package. | Extra | `brew install --cask font-sf-mono-nerd-font` |
| [`font-symbols-only-nerd-font`](https://formulae.brew.sh/cask/font-symbols-only-nerd-font) (3.5.1) | Nerd Font symbols. | Extra | `brew install --cask font-symbols-only-nerd-font` |
| [`fuse-t-sshfs`](https://github.com/macos-fuse-t/fuse-t) (1.0.2) | SSHFS file-system extension for FUSE-T. | Extra; untrusted tap | Review the tap/cask first; Homebrew currently refuses to enumerate this cask. |
| [`gcloud-cli`](https://formulae.brew.sh/cask/gcloud-cli) (567.0.0) | Google Cloud SDK/CLI. | Extra | `brew install --cask gcloud-cli` |
| [`github`](https://formulae.brew.sh/cask/github) (3.4.3) | GitHub Desktop client. | Extra | `brew install --cask github` |
| [`handbrake`](https://formulae.brew.sh/cask/handbrake) (1.11.2) | Alternate HandBrake cask receipt for the app above. | Extra alias/receipt | Prefer the declared `brew install --cask handbrake-app`. |
| [`jdownloader`](https://formulae.brew.sh/cask/jdownloader) (48254) | Download manager. | Extra | `brew install --cask jdownloader` |
| [`keka`](https://formulae.brew.sh/cask/keka) (1.3.5) | Archive manager. | Extra | `brew install --cask keka` |
| [`keyboard-maestro`](https://formulae.brew.sh/cask/keyboard-maestro) (11.0.4) | Keyboard/macro automation. | Extra | `brew install --cask keyboard-maestro` |
| [`localsend`](https://formulae.brew.sh/cask/localsend) (1.18.2) | Local-network file transfer. | Baseline | `brew install --cask localsend` |
| [`macfuse`](https://formulae.brew.sh/cask/macfuse) (5.1.3) | macOS FUSE file-system framework. | Baseline | `brew install --cask macfuse` |
| [`microsoft-auto-update`](https://formulae.brew.sh/cask/microsoft-auto-update) (4.64) | Microsoft Office updater. | Extra | `brew install --cask microsoft-auto-update` |
| [`microsoft-remote-desktop`](https://formulae.brew.sh/cask/microsoft-remote-desktop) (10.9.4) | Microsoft Remote Desktop client. | Extra | `brew install --cask microsoft-remote-desktop` |
| [`obsidian`](https://formulae.brew.sh/cask/obsidian) (1.14.5) | Markdown knowledge base/notes app. | Baseline | `brew install --cask obsidian` |
| [`ollama-app`](https://formulae.brew.sh/cask/ollama-app) (0.40.16) | Local LLM desktop app. | Baseline | `brew install --cask ollama-app` |
| [`opencode-desktop`](https://formulae.brew.sh/cask/opencode-desktop) (2.3.0) | OpenCode desktop client. | Baseline | `brew install --cask opencode-desktop` |
| [`opera`](https://formulae.brew.sh/cask/opera) (140.0.6074.18) | Opera web browser. | Extra | `brew install --cask opera` |
| [`qlcolorcode`](https://formulae.brew.sh/cask/qlcolorcode) (4.1.0) | Quick Look source-code highlighting. | Extra | `brew install --cask qlcolorcode` |
| [`qlstephen`](https://formulae.brew.sh/cask/qlstephen) (1.5.1) | Quick Look support for plain-text files. | Extra | `brew install --cask qlstephen` |
| [`quicklook-json`](https://formulae.brew.sh/cask/quicklook-json) (2, 1.0) | Quick Look JSON preview. | Extra | `brew install --cask quicklook-json` |
| [`rar`](https://formulae.brew.sh/cask/rar) (7.23) | RAR archive command-line tools. | Extra | `brew install --cask rar` |
| [`sf-symbols`](https://formulae.brew.sh/cask/sf-symbols) (6) | Apple SF Symbols browser. | Extra | `brew install --cask sf-symbols` |
| [`spotify`](https://formulae.brew.sh/cask/spotify) (1.2.22) | Music streaming client. | Extra | `brew install --cask spotify` |
| [`steam`](https://formulae.brew.sh/cask/steam) (4.0) | PC game distribution/client. | Extra | `brew install --cask steam` |
| [`suspicious-package`](https://formulae.brew.sh/cask/suspicious-package) (4.6) | Inspect macOS installer packages. | Extra | `brew install --cask suspicious-package` |
| [`syntax-highlight`](https://formulae.brew.sh/cask/syntax-highlight) (2.1.32) | Quick Look syntax-highlighting plugin. | Extra | `brew install --cask syntax-highlight` |
| [`thonny`](https://formulae.brew.sh/cask/thonny) (5.0.1) | Beginner-friendly Python IDE. | Extra | `brew install --cask thonny` |
| [`tor-browser`](https://formulae.brew.sh/cask/tor-browser) (15.0.26) | Tor Browser privacy browser. | Baseline | `brew install --cask tor-browser` |
| [`visual-studio-code`](https://formulae.brew.sh/cask/visual-studio-code) (1.144.0) | Microsoft Visual Studio Code editor. | Baseline | `brew install --cask visual-studio-code` |
| [`vorssaint`](https://formulae.brew.sh/cask/vorssaint) (3.4.4) | Menu-bar toolkit with keep-awake, system monitor, and volume mixer. | Extra | `brew install --cask vorssaint` |
| [`whatsapp`](https://formulae.brew.sh/cask/whatsapp) (26.30.20) | WhatsApp desktop messenger. | Extra | `brew install --cask whatsapp` |
| [`wkhtmltopdf`](https://formulae.brew.sh/cask/wkhtmltopdf) (0.12.6-2) | HTML-to-PDF command-line renderer. | Extra | `brew install --cask wkhtmltopdf` |
| [`xnviewmp`](https://formulae.brew.sh/cask/xnviewmp) (1.11.2) | Image viewer/organizer. | Extra | `brew install --cask xnviewmp` |

## Homebrew Formulae Installed for Direct Use

The main table covers the 106 formulae returned by `brew leaves` after `duti`
was installed during this audit, plus the
dotfiles-declared formulas installed as dependencies. The next table covers
additional installed-on-request formulae which Homebrew currently treats as
dependencies. Other transitive libraries are resolved automatically during a
rebuild. `dotfiles` package files remain the managed baseline; “extra” means
installed locally but not declared there.

| Formula (installed version) | What it does | Dotfiles | Reinstall |
| --- | --- | --- | --- |
| [`adwaita-icon-theme`](https://formulae.brew.sh/formula/adwaita-icon-theme) (51.0) | GNOME/GTK icon theme. | Extra | `brew install adwaita-icon-theme` |
| [`age`](https://formulae.brew.sh/formula/age) (1.3.2) | Modern file encryption tool. | Baseline | `brew install age` |
| [`ata`](https://formulae.brew.sh/formula/ata) (2.0.4) | ChatGPT in the terminal. | Extra | `brew install ata` |
| [`atuin`](https://formulae.brew.sh/formula/atuin) (18.24.8) | Searchable/syncable shell history. | Baseline | `brew install atuin` |
| [`azure-cli`](https://formulae.brew.sh/formula/azure-cli) (2.90.0) | Microsoft Azure CLI. | Extra | `brew install azure-cli` |
| [`bash`](https://formulae.brew.sh/formula/bash) (5.3.20) | Modern Bash shell. | Baseline | `brew install bash` |
| [`bat`](https://formulae.brew.sh/formula/bat) (0.26.1) | `cat` replacement with syntax highlighting. | Baseline | `brew install bat` |
| [`brightness`](https://formulae.brew.sh/formula/brightness) (1.2) | Change display brightness from CLI. | Extra | `brew install brightness` |
| [`btop`](https://formulae.brew.sh/formula/btop) (1.4.8) | System resource monitor. | Baseline | `brew install btop` |
| [`bzip2`](https://formulae.brew.sh/formula/bzip2) (1.0.8) | Compression utility/library. | Extra | `brew install bzip2` |
| [`cdrtools`](https://formulae.brew.sh/formula/cdrtools) (3.02a09) | Optical disc authoring tools. | Extra | `brew install cdrtools` |
| [`cmake`](https://formulae.brew.sh/formula/cmake) (4.5.0) | Cross-platform build system. | Extra | `brew install cmake` |
| [`curl`](https://formulae.brew.sh/formula/curl) (8.23.0) | HTTP/HTTPS and file-transfer client. | Baseline | `brew install curl` |
| [`dbus`](https://formulae.brew.sh/formula/dbus) (1.16.4) | Message bus needed by KDE Connect. | Baseline | `brew install dbus` |
| [`direnv`](https://formulae.brew.sh/formula/direnv) (2.38.2) | Per-directory environment loader. | Baseline | `brew install direnv` |
| [`docker`](https://formulae.brew.sh/formula/docker) (29.9.3) | Docker command-line client. | Baseline | `brew install docker` |
| [`eza`](https://formulae.brew.sh/formula/eza) (0.23.5) | Modern `ls` replacement. | Baseline | `brew install eza` |
| [`expat`](https://formulae.brew.sh/formula/expat) (2.10.0) | XML parser used by command-line tools. | Extra | `brew install expat` |
| [`fastfetch`](https://formulae.brew.sh/formula/fastfetch) (2.71.0) | System information summary. | Baseline | `brew install fastfetch` |
| [`fd`](https://formulae.brew.sh/formula/fd) (10.5.2) | Fast, friendly file finder. | Baseline | `brew install fd` |
| [`felixkratz/formulae/borders`](https://formulae.brew.sh/formula/borders) (1.9.0) | Window-border helper; same formula as `borders`. | Baseline | `brew install felixkratz/formulae/borders` |
| [`flux`](https://formulae.brew.sh/formula/flux) (2.10.0) | Flux GitOps CLI. | Extra | `brew install fluxcd/tap/flux` |
| [`fzf`](https://formulae.brew.sh/formula/fzf) (0.75.0) | Fuzzy finder for shell and terminal. | Baseline | `brew install fzf` |
| [`gcc`](https://formulae.brew.sh/formula/gcc) (16.2.0) | GNU compiler toolchain. | Extra | `brew install gcc` |
| [`gh`](https://formulae.brew.sh/formula/gh) (2.104.0) | GitHub CLI. | Baseline | `brew install gh` |
| [`git`](https://formulae.brew.sh/formula/git) (2.56.1) | Distributed version control. | Baseline | `brew install git` |
| [`git-delta`](https://formulae.brew.sh/formula/git-delta) (0.20.1) | Syntax-aware Git diff pager. | Baseline | `brew install git-delta` |
| [`git-filter-repo`](https://formulae.brew.sh/formula/git-filter-repo) (2.47.0) | Rewrite/filter Git history. | Extra | `brew install git-filter-repo` |
| [`go`](https://formulae.brew.sh/formula/go) (1.27.4) | Go programming language toolchain. | Extra | `brew install go` |
| [`gtkmm3`](https://formulae.brew.sh/formula/gtkmm3) (3.24.11) | C++ GTK3 interface library. | Extra | `brew install gtkmm3` |
| [`helm`](https://formulae.brew.sh/formula/helm) (4.3.2) | Kubernetes package manager. | Baseline | `brew install helm` |
| [`htop`](https://formulae.brew.sh/formula/htop) (3.5.3) | Interactive process monitor. | Baseline | `brew install htop` |
| [`httrack`](https://formulae.brew.sh/formula/httrack) (3.51.0) | Website copier/offline browser. | Extra | `brew install httrack` |
| [`hugo`](https://formulae.brew.sh/formula/hugo) (0.169.0) | Static website generator. | Extra | `brew install hugo` |
| [`icu4c@76`](https://formulae.brew.sh/formula/icu4c@76) (76.1_2) | Unicode/globalization libraries. | Extra | `brew install icu4c@76` |
| [`imagemagick`](https://formulae.brew.sh/formula/imagemagick) (7.1.2-35) | Image conversion/processing tools. | Extra | `brew install imagemagick` |
| [`jq`](https://formulae.brew.sh/formula/jq) (1.8.2) | JSON processor. | Baseline | `brew install jq` |
| [`jsoncpp`](https://formulae.brew.sh/formula/jsoncpp) (1.9.8) | C++ JSON library. | Extra | `brew install jsoncpp` |
| [`k3d`](https://formulae.brew.sh/formula/k3d) (5.9.0) | Run k3s Kubernetes clusters in Docker. | Extra | `brew install k3d` |
| [`k8sgpt`](https://formulae.brew.sh/formula/k8sgpt) (0.4.41) | Diagnose Kubernetes clusters. | Extra | `brew install k8sgpt` |
| [`k9s`](https://formulae.brew.sh/formula/k9s) (0.51.0) | Terminal UI for Kubernetes. | Extra | `brew install derailed/k9s/k9s` |
| [`kubectx`](https://formulae.brew.sh/formula/kubectx) (0.11.0) | Switch Kubernetes contexts/namespaces. | Baseline | `brew install kubectx` |
| [`kubernetes-cli`](https://formulae.brew.sh/formula/kubernetes-cli) (1.37.2) | Kubernetes `kubectl` CLI. | Baseline | `brew install kubernetes-cli` |
| [`kubeseal`](https://formulae.brew.sh/formula/kubeseal) (0.41.2) | Sealed Secrets CLI. | Extra | `brew install kubeseal` |
| [`libiconv`](https://formulae.brew.sh/formula/libiconv) (1.19.1) | Character encoding conversion library. | Extra | `brew install libiconv` |
| [`lsd`](https://formulae.brew.sh/formula/lsd) (1.2.0) | Colorful `ls` alternative. | Extra | `brew install lsd` |
| [`lzip`](https://formulae.brew.sh/formula/lzip) (1.26) | Data compression utility. | Extra | `brew install lzip` |
| [`mactop`](https://formulae.brew.sh/formula/mactop) (2.1.6) | Apple Silicon system monitor. | Extra | `brew install mactop` |
| [`mailsy`](https://formulae.brew.sh/formula/mailsy) (5.0.0) | Temporary email address CLI. | Extra | `brew install mailsy` |
| [`make`](https://formulae.brew.sh/formula/make) (4.4.1) | GNU build automation. | Extra | `brew install make` |
| [`mas`](https://formulae.brew.sh/formula/mas) (7.0.0) | Mac App Store CLI. | Baseline | `brew install mas` |
| [`minikube`](https://formulae.brew.sh/formula/minikube) (1.39.0) | Local Kubernetes cluster. | Extra | `brew install minikube` |
| [`mpv`](https://formulae.brew.sh/formula/mpv) (0.42.0) | Command-line media player. | Extra | `brew install mpv` |
| [`msmtp`](https://formulae.brew.sh/formula/msmtp) (1.8.34) | SMTP client for scripts/mail tools. | Baseline | `brew install msmtp` |
| [`nano`](https://formulae.brew.sh/formula/nano) (9.3) | Terminal text editor. | Baseline | `brew install nano` |
| [`nanorc`](https://formulae.brew.sh/formula/nanorc) (2020.10.10) | Extra Nano syntax definitions. | Extra | `brew install nanorc` |
| [`ncdu`](https://formulae.brew.sh/formula/ncdu) (2.9.2) | Terminal disk-usage analyzer. | Baseline | `brew install ncdu` |
| [`neovim`](https://formulae.brew.sh/formula/neovim) (0.12.6) | Extensible Vim-based editor. | Baseline | `brew install neovim` |
| [`nnn`](https://formulae.brew.sh/formula/nnn) (5.3) | Terminal file manager. | Extra | `brew install nnn` |
| [`ollama`](https://formulae.brew.sh/formula/ollama) (0.40.16) | Local LLM runtime/CLI. | Extra formula; cask app is baseline | `brew install ollama` |
| [`anomalyco/tap/opencode`](https://formulae.brew.sh/formula/opencode) (1.19.5) | OpenCode terminal coding agent. | Baseline | `brew install anomalyco/tap/opencode` |
| [`pip-tools`](https://formulae.brew.sh/formula/pip-tools) (7.6.2_1) | Lock and sync Python requirements. | Baseline | `brew install pip-tools` |
| [`pipenv`](https://formulae.brew.sh/formula/pipenv) (2026.11.0) | Python virtualenv/dependency manager. | Extra | `brew install pipenv` |
| [`pipx`](https://formulae.brew.sh/formula/pipx) (1.18.16) | Install Python CLI apps in isolated envs. | Baseline | `brew install pipx` |
| [`popeye`](https://formulae.brew.sh/formula/popeye) (0.22.1) | Kubernetes resource sanitizer. | Extra | `brew install popeye` |
| [`poppler`](https://formulae.brew.sh/formula/poppler) (26.11.0) | PDF rendering/inspection tools. | Extra | `brew install poppler` |
| [`postgresql@14`](https://formulae.brew.sh/formula/postgresql@14) (14.25) | PostgreSQL database server/client. | Extra | `brew install postgresql@14` |
| [`powershell`](https://formulae.brew.sh/formula/powershell) (7.7.0) | Cross-platform PowerShell shell. | Extra | `brew install powershell` |
| [`pyenv`](https://formulae.brew.sh/formula/pyenv) (2.8.15) | Manage Python versions. | Extra | `brew install pyenv` |
| [`python@3.11`](https://formulae.brew.sh/formula/python@3.11) (3.11.18) | Python 3.11 interpreter. | Extra | `brew install python@3.11` |
| [`python@3.12`](https://formulae.brew.sh/formula/python@3.12) (3.12.16) | Python 3.12 interpreter. | Extra | `brew install python@3.12` |
| [`qemu`](https://formulae.brew.sh/formula/qemu) (11.1.3) | Machine emulator and virtualizer. | Extra | `brew install qemu` |
| [`qrencode`](https://formulae.brew.sh/formula/qrencode) (4.1.1_1) | Generate QR codes. | Extra | `brew install qrencode` |
| [`rclone`](https://formulae.brew.sh/formula/rclone) (1.76.0) | Sync files with cloud/object storage. | Extra | `brew install rclone` |
| [`restic`](https://formulae.brew.sh/formula/restic) (0.19.1) | Encrypted deduplicating backups. | Baseline | `brew install restic` |
| [`resvg`](https://formulae.brew.sh/formula/resvg) (0.50.0) | SVG renderer/converter. | Extra | `brew install resvg` |
| [`ripgrep`](https://formulae.brew.sh/formula/ripgrep) (15.2.0) | Fast recursive text search (`rg`). | Baseline | `brew install ripgrep` |
| [`rsync`](https://formulae.brew.sh/formula/rsync) (3.5.2) | Incremental file synchronization. | Baseline | `brew install rsync` |
| [`s3cmd`](https://formulae.brew.sh/formula/s3cmd) (2.4.0_2) | Amazon S3 command-line client. | Extra | `brew install s3cmd` |
| [`sevenzip`](https://formulae.brew.sh/formula/sevenzip) (26.06) | 7-Zip archive utility. | Extra | `brew install sevenzip` |
| [`shellcheck`](https://formulae.brew.sh/formula/shellcheck) (0.11.0) | Shell script static analyzer. | Baseline | `brew install shellcheck` |
| [`sops`](https://formulae.brew.sh/formula/sops) (3.13.3) | Encrypt/decrypt structured secrets files. | Extra | `brew install sops` |
| [`spdlog`](https://formulae.brew.sh/formula/spdlog) (1.17.0) | C++ logging library. | Extra | `brew install spdlog` |
| [`speedtest-cli`](https://formulae.brew.sh/formula/speedtest-cli) (2.1.3_2) | Speedtest.net CLI. | Extra | `brew install speedtest-cli` |
| [`stow`](https://formulae.brew.sh/formula/stow) (2.4.1) | Symlink package manager used by this repo. | Baseline | `brew install stow` |
| [`synergy-core`](https://formulae.brew.sh/formula/synergy-core) (1.22.2) | Synergy keyboard/mouse sharing. | Extra | `brew install synergy-core` |
| [`tailscale`](https://formulae.brew.sh/formula/tailscale) (1.104.7) | Tailscale CLI and daemon. | lamac profile | `brew install tailscale` |
| [`siderolabs/tap/talosctl`](https://formulae.brew.sh/formula/talosctl) (1.14.5) | Talos Linux cluster/node management. | Extra | `brew install siderolabs/tap/talosctl` |
| [`taskell`](https://formulae.brew.sh/formula/taskell) (1.11.4) | Terminal Kanban board. | Extra | `brew install taskell` |
| [`telnet`](https://formulae.brew.sh/formula/telnet) (308) | Telnet client. | Baseline | `brew install telnet` |
| [`terminal-notifier`](https://formulae.brew.sh/formula/terminal-notifier) (3.1.0) | Send macOS notifications from CLI. | Baseline | `brew install terminal-notifier` |
| [`hashicorp/tap/terraform`](https://formulae.brew.sh/formula/terraform) (1.17.2) | Infrastructure-as-code CLI. | Extra | `brew install hashicorp/tap/terraform` |
| [`caarlos0/tap/timer`](https://formulae.brew.sh/formula/timer) (1.4.6) | Terminal countdown timer. | Baseline | `brew install caarlos0/tap/timer` |
| [`tldr`](https://formulae.brew.sh/formula/tldr) (1.6.1) | Concise community command examples. | Baseline | `brew install tldr` |
| [`tmux`](https://formulae.brew.sh/formula/tmux) (3.8) | Terminal multiplexer. | Baseline | `brew install tmux` |
| [`tor`](https://formulae.brew.sh/formula/tor) (0.4.9.16) | Tor network daemon/client. | Extra | `brew install tor` |
| [`hashicorp/tap/vault`](https://formulae.brew.sh/formula/vault) (2.2.2) | HashiCorp Vault CLI. | Extra | `brew install hashicorp/tap/vault` |
| [`virtualenv`](https://formulae.brew.sh/formula/virtualenv) (21.15.6) | Create isolated Python environments. | Baseline | `brew install virtualenv` |
| [`wakeonlan`](https://formulae.brew.sh/formula/wakeonlan) (0.50) | Send Wake-on-LAN packets. | Extra | `brew install wakeonlan` |
| [`watch`](https://formulae.brew.sh/formula/watch) (4.0.7) | Repeat a command and refresh its output. | Extra | `brew install watch` |
| [`wget`](https://formulae.brew.sh/formula/wget) (1.25.0_2) | Network file retriever. | Baseline | `brew install wget` |
| [`wifi-password`](https://formulae.brew.sh/formula/wifi-password) (0.1.0) | Show current Wi-Fi password in Terminal. | Extra | `brew install wifi-password` |
| [`wireguard-go`](https://formulae.brew.sh/formula/wireguard-go) (20250522) | Userspace WireGuard implementation. | Extra | `brew install wireguard-go` |
| [`yazi`](https://formulae.brew.sh/formula/yazi) (26.9.1) | Terminal file manager. | Baseline | `brew install yazi` |
| [`yt-dlp`](https://formulae.brew.sh/formula/yt-dlp) (2026.10.26) | Feature-rich video/audio downloader. | Baseline | `brew install yt-dlp` |
| [`youtubedr`](https://formulae.brew.sh/formula/youtubedr) (2.10.8) | YouTube downloader CLI. | Extra | `brew install youtubedr` |
| [`yq`](https://formulae.brew.sh/formula/yq) (4.54.3) | YAML/JSON/XML/CSV processor. | Extra | `brew install yq` |
| [`zlib`](https://formulae.brew.sh/formula/zlib) (1.4) | Compression library. | Extra | `brew install zlib` |
| [`zoxide`](https://formulae.brew.sh/formula/zoxide) (0.10.0) | Smarter directory navigation for shells. | Baseline | `brew install zoxide` |
| [`zsh`](https://formulae.brew.sh/formula/zsh) (5.9.2) | Z shell. | Baseline | `brew install zsh` |
| [`duti`](https://formulae.brew.sh/formula/duti) (1.5.4_1) | Set default macOS apps by file type/URL scheme. | Baseline | `brew install duti` |

### Additional Directly Requested Formulae

These are installed and marked as directly requested by Homebrew, but do not
appear in `brew leaves` because another installed formula also depends on them.

| Formula (installed version) | What it does | Reinstall |
| --- | --- | --- |
| [`at-spi2-core`](https://formulae.brew.sh/formula/at-spi2-core) (2.62.1) | Accessibility protocol/daemon for GTK apps. | `brew install at-spi2-core` |
| [`atkmm@2.28`](https://formulae.brew.sh/formula/atkmm@2.28) (2.28.5) | C++ interface for GTK accessibility toolkit. | `brew install atkmm@2.28` |
| [`cairo`](https://formulae.brew.sh/formula/cairo) (1.18.6) | Vector graphics library. | `brew install cairo` |
| [`cairomm@1.14`](https://formulae.brew.sh/formula/cairomm@1.14) (1.14.6) | C++ interface for Cairo graphics. | `brew install cairomm@1.14` |
| [`ffmpeg`](https://formulae.brew.sh/formula/ffmpeg) (9.0.2_1) | Audio/video playback and conversion tools. | `brew install ffmpeg` |
| [`fmt`](https://formulae.brew.sh/formula/fmt) (12.2.1) | C++ formatting library. | `brew install fmt` |
| [`gettext`](https://formulae.brew.sh/formula/gettext) (1.0) | GNU localization tools/libraries. | `brew install gettext` |
| [`glib`](https://formulae.brew.sh/formula/glib) (2.90.1) | Core GLib application library. | `brew install glib` |
| [`glibmm@2.66`](https://formulae.brew.sh/formula/glibmm@2.66) (2.66.10) | C++ interface to GLib. | `brew install glibmm@2.66` |
| [`gtk+3`](https://formulae.brew.sh/formula/gtk+3) (3.24.52_1) | GTK 3 GUI toolkit. | `brew install gtk+3` |
| [`harfbuzz`](https://formulae.brew.sh/formula/harfbuzz) (15.1.0) | OpenType text shaping engine. | `brew install harfbuzz` |
| [`hicolor-icon-theme`](https://formulae.brew.sh/formula/hicolor-icon-theme) (0.18) | FreeDesktop fallback icon theme. | `brew install hicolor-icon-theme` |
| [`libffi`](https://formulae.brew.sh/formula/libffi) (3.8.0) | Foreign-function interface library. | `brew install libffi` |
| [`libzip`](https://formulae.brew.sh/formula/libzip) (1.12.1) | Read/write ZIP archives from software. | `brew install libzip` |
| [`node`](https://formulae.brew.sh/formula/node) (26.13.1) | JavaScript runtime. | `brew install node` |
| [`openssl@3`](https://formulae.brew.sh/formula/openssl@3) (3.5.9) | OpenSSL cryptography/TLS toolkit. | `brew install openssl@3` |
| [`pango`](https://formulae.brew.sh/formula/pango) (1.58.2) | Text layout/rendering library. | `brew install pango` |
| [`pangomm@2.46`](https://formulae.brew.sh/formula/pangomm@2.46) (2.46.5) | C++ interface for Pango. | `brew install pangomm@2.46` |
| [`pkgconf`](https://formulae.brew.sh/formula/pkgconf) (3.0.10) | Compiler/linker metadata helper. | `brew install pkgconf` |
| [`sqlite`](https://formulae.brew.sh/formula/sqlite) (3.54.1) | SQLite database command-line tools. | `brew install sqlite` |
| [`xorgproto`](https://formulae.brew.sh/formula/xorgproto) (2026.1) | X.Org protocol headers. | `brew install xorgproto` |
| [`xz`](https://formulae.brew.sh/formula/xz) (5.8.4) | XZ/LZMA compression tools and library. | `brew install xz` |

## App Store Apps

`mas list` showed these installed Mac App Store apps:

| App | ID | Dotfiles | Reinstall |
| --- | ---: | --- | --- |
| Dark Reader for Safari | 1438243180 | Baseline | `mas install 1438243180` |
| HotKey | 975890633 | Extra | `mas install 975890633` |
| Network Radar | 507659816 | Extra | `mas install 507659816` |
| Pure Paste | 1611378436 | Baseline | `mas install 1611378436` |
| Vinegar | 1591303229 | Baseline | `mas install 1591303229` |

`Brainwave Studio` (548229245) has a Mac App Store receipt but was not returned
by `mas list`; sign into the Apple ID that owns it and reinstall from Purchased.
`Just Press Record` (1033342465, $6.99 at snapshot time) is declared but absent;
the account must own it before `mas install 1033342465` can restore it. WiFiman
and SourceView were installed as iOS App Store apps; use the App Store's
iPhone/iPad purchases view rather than `mas`.

## Installer and Extension Receipts

`pkgutil --pkgs` also finds components installed by application installers.
These are not standalone apps and usually return when their parent app/driver is
reinstalled.

| Component | Purpose / parent | Reinstall |
| --- | --- | --- |
| BlackHole 2ch (`audio.existential.BlackHole2ch`) | Virtual audio routing driver. | `open https://existential.audio/blackhole/` |
| DisplayLink Manager (`com.displaylink.displaylinkmanagerapp`) | External display driver/software. | `open https://www.synaptics.com/products/displaylink-graphics/downloads/macos` |
| Logitech Plugin Service / RightSight | Logitech Options+ video/device helpers. | `brew install --cask 'logi-options+'` |
| FUSE-T and macFUSE components | Filesystem extensions used by their parent apps. | `brew install --cask fuse-t macfuse` |
| SSHFS receipt (`org.sshfs.1.0.2`) | SSH-mounted filesystem helper. | Review `fuse-t-sshfs` in the cask table; it currently comes from an untrusted tap. |
| Google Drive File Stream/Keystone | Drive sync and Google app updater. | Reinstall Google Drive from its official download page above. |
| Microsoft Office/OneDrive/Teams packages | Office apps, licensing, updater, OneDrive and Teams support files. | Reinstall Microsoft 365/OneDrive/Teams from their vendor installers or their listed casks. |
| Zoom audio/video package | Zoom device integration. | Reinstall Zoom from <https://zoom.us/download>. |
| TDR Nova and Plogue audio plugins/content | Audio plug-ins and sample packs (AU/VST/VST3/AAX). | Reinstall from the vendors/account installers; these are not dotfiles-managed. |
| Capital One Shopping helper (`com.wikibuy.mac-app`) | Browser shopping helper receipt. | Reinstall the browser extension if still wanted. |
| Claude/Shottr/Desktoppr update receipts | App updater/support receipts for apps listed above. | Reinstall the parent app from its listed source. |

## User-Level CLI Package Managers

These installs are outside the Homebrew package lists:

| Package | Current version | Purpose | Reinstall |
| --- | --- | --- | --- |
| `@tuyapi/cli` (npm global) | 1.18.3 | CLI for Tuya smart-home devices. | `npm install --global @tuyapi/cli@1.18.3` · [project](https://github.com/TuyaAPI/cli) |
| `spotdl` (pipx) | 4.5.0 (Python 3.14.5) | Spotify playlist/track metadata and audio downloader. | `pipx install spotdl` · [project](https://github.com/spotDL/spotify-downloader) |
| `bootdev` (`~/go/bin`) | v1.32.6 | Companion CLI for Boot.dev coding lessons. | `go install github.com/bootdotdev/bootdev@latest` · [project](https://github.com/bootdotdev/bootdev) |
| Python `--user` packages | None listed | No packages installed in the current user's Python `--user` site. | Check with `python3 -m pip list --user`. |
| Cargo-installed applications | Cargo unavailable | `cargo install --list` could not run because Rust/Cargo is not installed. | Install Rust only if you still need this package manager. |

The active system Ruby also reports these non-default gems: CFPropertyList
2.3.6, libxml-ruby 3.2.1, mini_portile2 2.8.0, nokogiri 1.13.8, rake 12.3.3,
and sqlite3 1.3.13. They are libraries/tooling rather than standalone apps;
identify which parent installer needs them before manually reinstalling.

## Inventory Commands

Run these after rebuilding to capture the new machine's package/app state:

```bash
brew list --formula --versions
brew leaves
ls -1 /opt/homebrew/Caskroom
mas list
system_profiler SPApplicationsDataType -detailLevel mini
pkgutil --pkgs
npm list --global --depth=0
pipx list
python3 -m pip list --user
gem list --local
ls -1 "$HOME/go/bin"
dotfiles status
dotfiles doctor
```

`brew list --cask --versions` is useful once the untrusted
`macos-fuse-t/cask/fuse-t-sshfs` entry has been reviewed. The inventory above
does not approve that tap or install that cask. For exact manually installed
app versions, check the app's About panel or its `Info.plist`; bundle versions
can auto-update independently of the original cask receipt.
