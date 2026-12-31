# dotfiles

Personal machine rebuild kit using Git, Bash, and GNU Stow.

Git is the source of truth for system intent. Secrets, private keys, recovery
packs, logs, and machine-local credentials do not live in this repo.

## What This Does

- Installs declared packages for Omarchy, Debian/Ubuntu, and macOS machines.
- Applies real config files from `stow/` into `$HOME` with GNU Stow.
- Uses layers: `global`, `os-<os>`, then `profile-<hostname>-<os>`.
- Provides one daily command: `dotfiles`.
- Avoids Ansible, Nix, templates, and generated config frameworks.

## Quick Start

Bootstrap is for the first run on a new machine. It clones `~/dotfiles`,
installs prerequisites, installs Oh My Zsh, links `~/.local/bin/dotfiles`, and
runs `dotfiles update`. It is safe to rerun. Existing config is never silently
overwritten: choose backup once and files land in
`~/.dotfiles-backup/YYYY-MM-DD-HHMMSS-PID/`.

### Omarchy desktop

Set the hostname first so the right profile is selected (current profiles:
`nox`, `fornax`, [lux](profiles/lux.md)).
Choose **1** at the conflict prompt to back up local files once for all layers.

```bash
curl -fsSL https://raw.githubusercontent.com/jfrancolopez/dotfiles/refs/heads/main/scripts/bootstrap.sh | bash
exec zsh
dotfiles status
dotfiles doctor
```

Finish the [post-bootstrap checklist](first-time-setup.md#4-manual-post-bootstrap-steps),
including [Zen](zen.md), [Espanso](espanso.md) and private logins.

### Border Preview (Omarchy)

Open **Border Preview** in the app launcher. Click a swatch or use the
arrow keys to try colors and gradients. **O** tries Lumon, **H** tries
Hyprland and **Space** toggles the active border. The intensity slider
scales each preset's opacity. Inactive borders are unchanged.

**Save locally** (Ctrl+S) keeps the selection, including Off, across
reboots and updates on this computer only. Closing discards any further
previews. **Reset** then **Save locally** removes the override and restores
the shared green. The local preference is `~/.local/state/dotfiles/border-preview`.

### Mac

Install Homebrew from `https://brew.sh`, then follow
[`macos-first-time-setup.md`](macos-first-time-setup.md). The personal Mac uses
hostname `lamac` and profile `profile-lamac-macos`.

### Debian/Ubuntu server (minimal)

Headless servers get the terminal-only experience (zsh + shared aliases +
tmux/TDL + lightweight vi/nano + Yazi when available), never desktop packages:

```bash
curl -fsSL https://raw.githubusercontent.com/jfrancolopez/dotfiles/refs/heads/main/scripts/bootstrap.sh | bash -s -- --minimal
```

`--minimal` is a guard, not a separate mode: on Debian/Ubuntu the flow is
identical to plain bootstrap; on Omarchy/macOS it refuses to run. Details,
work-vs-personal guidance, and hardening: [`server-minimal.md`](server-minimal.md).

## Daily Use

```bash
dotfiles status    # machine, layers, package drift, sync state
dotfiles update    # pull, install missing packages, re-stow layers
dotfiles apply     # re-stow only, after editing configs locally
dotfiles doctor    # health checks
dotfiles check-omarchy  # check managed Lua and bar files, links and live desktop
dotfiles recovery  # encrypted recovery-pack setup/status/send
```

Use dry runs before risky changes:

```bash
dotfiles update --dry-run
dotfiles apply --dry-run
```

Forgot a shortcut or alias? The registry is searchable:

```bash
dotfiles commands search tmux
```

Omarchy desktop window-manager shortcuts are documented in
[`omarchy-keybindings.md`](omarchy-keybindings.md).

Local Ollama/OpenCode workflow: [`local-llm.md`](local-llm.md). For leaving
fornax online safely: [`fornax-away-mode.md`](fornax-away-mode.md).

Espanso installation and private snippets: [`espanso.md`](espanso.md).

Fallback if PATH is broken:

```bash
~/dotfiles/scripts/dotfiles status
```

## Profiles

The profile comes from `hostname -s` plus detected OS:

```text
stow/profile-<hostname>-<os>/
packages/profile-<hostname>-<os>/
```

Examples: `profile-nox-omarchy`, `profile-fornax-omarchy`,
`profile-lamac-macos`. If the profile directory does not exist, only `global`
and `os-<os>` apply (this is how minimal servers work).

To test another profile without renaming the machine:

```bash
DOTFILES_PROFILE=profile-nox-omarchy dotfiles apply --dry-run
```

To switch permanently, rename the host or create the matching stow and
package directories.

## Package Policy

Always prefer prebuilt binaries: official repository packages first, then
official binary packages, then maintained AUR `*-bin` packages. Source builds
(including `*-git`) are last-resort only and must be explicitly allowed in
validation.

Omarchy bootstrap installs only configured repository packages. It lists
optional AUR packages without installing an AUR helper or building software.
Use Omarchy's AUR menu for reviewed installs and approve source builds
separately. Chrome and [Zen](zen.md) come from Omarchy's signed repository.

## Public and private settings

This repository ships portable defaults and examples. Keep real values in
private files outside the checkout:

| Data | Private location |
|---|---|
| SSH aliases, addresses and usernames | `~/.ssh/config.local` |
| Git identity | `~/.gitconfig.local` |
| Tailscale trusted networks | `~/.config/dotfiles/tailscale-networks.local` |
| Lan Mouse peer addresses and fingerprints | `~/.config/lan-mouse/config.toml` |
| OpenCode endpoints and provider settings | `~/.config/opencode/opencode.json` |
| macOS private resolver | Set `DOTFILES_MACOS_RESOLVER_FILE` in local shell environment to a private resolver file named for the DNS domain |
| Espanso snippets and GUI state | A real `~/.config/espanso/` directory; see [Espanso setup](espanso.md) |

Before updating an existing checkout, copy any of these settings that still
live in Git or through Stow symlinks to private files. Save the contents
**before** replacing an old symlink. The public examples do not supply
addresses, fingerprints, secrets, or command history. Do not point history
files, the Atuin state directory, or browser profiles into the repo.

On Debian/Ubuntu, package lists stay stock-repo-only; anything needing a
third-party apt repo is a per-machine profile opt-in.

## Git And SSH

GitHub needs SSH (HTTPS password auth is gone). The guided path:

```bash
dotfiles git setup-ssh
```

It walks through key generation, adding the key to GitHub, and switching the
repo remote — prompting before every change. Manual steps and troubleshooting:
[`git-github-cheatsheet.md`](git-github-cheatsheet.md).

For server access from a new laptop, see
[`server-minimal.md#add-a-new-laptop-ssh-key-to-a-server`](server-minimal.md#add-a-new-laptop-ssh-key-to-a-server).
Private keys belong in the encrypted recovery pack, not Git; see
[`recovery-pack.md`](recovery-pack.md).

Recovery packs are built and emailed with:

```bash
dotfiles recovery setup
dotfiles recovery send
```

Store `~/.config/age/recovery.txt`, the printed `age1...` recipient, and the
Gmail app password securely outside the machine.

If `dotfiles update` finds local changes in the repo, it skips the pull and
asks: continue without pulling (recommended), stash then pull, or reset
(destructive, explicit confirmation only). Inspect first:

```bash
git status --short --branch
git diff --name-only
```

## Validate The System

Any machine:

```bash
dotfiles status
dotfiles doctor
git -C ~/dotfiles status --short --branch
```

Omarchy only:

```bash
hyprctl configerrors
hyprctl monitors
command -v ghostty zen-browser google-chrome-stable firefox atuin zoxide yazi omasnap tailscale
```

Repo checks after editing scripts or packages:

```bash
shellcheck -x bootstrap.sh scripts/*.sh scripts/lib/*.sh
DOTFILES_FULL_HOOK=1 scripts/validate-bootstrap.sh
./bootstrap.sh --dry-run --profile profile-lux-omarchy
./bootstrap.sh --dry-run --profile profile-fornax-omarchy
./bootstrap.sh --dry-run --profile profile-nox-omarchy
DOTFILES_BOOTSTRAP_OS=debian ./bootstrap.sh --dry-run --minimal
```

## Upgrading Omarchy

Before `omarchy update`, check `git -C ~/dotfiles status --short` and save
intentional changes. Keep an off-device backup and a working boot fallback.
`dotfiles update` updates this checkout and packages; Omarchy's own updater
handles OS migrations. Avoid refreshing managed files to stock defaults:
a refresh can write through a Stow link into the checkout.

The `90-dotfiles` post-update hook reports changed Hyprland and bar files,
replaced links, live configuration errors and disabled bar widgets. It does
not undo edits or block upgrades. Run `dotfiles check-omarchy` again inside
the desktop after login. Review reported diffs, including intentional edits.
For link conflicts inspect `dotfiles apply --dry-run --verbose` before
applying. A clean link plan alone cannot detect edits through a symlink.

## All Docs

Setup and rebuild:

- [`first-time-setup.md`](first-time-setup.md) — new Omarchy machine walkthrough.
- [`profiles/lux.md`](profiles/lux.md) — Surface Pro 7 touch, cameras and recovery.
- [`zen.md`](zen.md) — browser shortcuts and portable startup settings.
- [`espanso.md`](espanso.md) — optional Wayland text expansion.
- [`macos-first-time-setup.md`](macos-first-time-setup.md) — new Mac walkthrough.
- [`macos-personal.md`](macos-personal.md) — personal Mac specifics.
- [`server-minimal.md`](server-minimal.md) — headless Debian/Ubuntu servers, hardening, work vs personal.
- [`recovery-pack.md`](recovery-pack.md) — encrypted backup for SSH keys, exports, and disaster recovery material.

Terminal workflow:

- [`atuin.md`](atuin.md) — Atuin shell-history setup, daily commands, server policy, and recovery notes.
- [`terminal-cheatsheet.md`](terminal-cheatsheet.md) — daily terminal commands, aliases, fzf, zoxide, delta, tmux/TDL, Ghostty/tmux clipboard workflow, history, diagnostics.
- [`git-github-cheatsheet.md`](git-github-cheatsheet.md) — git commands and GitHub SSH.

Desktop and machines:

- [`where-to-edit.md`](where-to-edit.md) — which file to touch for a given change.
- [`autostart.md`](autostart.md) — login/startup item management.
- [`wallpapers.md`](wallpapers.md) — wallpaper rotation.
- [`kvm-sharing.md`](kvm-sharing.md) — lan-mouse keyboard/mouse sharing between machines.
- [`omarchy-virtualization.md`](omarchy-virtualization.md) — Windows VMs on Omarchy.
- [`profiles/fornax-windows-virtualization.md`](profiles/fornax-windows-virtualization.md) — FORNAX `guinds` raw-disk Windows VM settings and replication notes.
- [`omarchy-dockurr-windows.md`](omarchy-dockurr-windows.md) — dockurr-based Windows with RDP.
- [`omarchy-dualboot-windows.md`](omarchy-dualboot-windows.md) — native Windows dual boot (manual, optional).
