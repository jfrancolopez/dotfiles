# Fresh Omarchy 4 installation

Before wiping a machine, verify your [recovery pack](recovery-pack.md) and
back up personal files, private Espanso YAML and unsynced browser data.
Capture [Zen shortcut overrides](zen.md) on the source machine before
reinstalling. Commit and push any reviewed changes you want to restore.
Verify an encrypted pack from another device with access to the separate
AGE identity before erasing the original. The pack includes the Lan Mouse
certificate, but `~/.config/lan-mouse/config.toml` needs its own private
backup. Verify browser sync or export bookmarks separately. Neither a
local snapshot nor `~/.dotfiles-backup` survives formatting the disk.

## 1. Choose the hostname

Set a human hostname before bootstrapping. The repo does not force a naming
scheme; it only derives the profile directory from the hostname and OS.

Examples:

```bash
hostname -s
# lux, nox or fornax
```

Set the correct name during installation, before launching Chrome. If needed,
run `sudo hostnamectl set-hostname lux` (substitute the actual name) and
reboot. Unknown hostnames get only the global and OS layers. Complete any
pending Omarchy system update before installing packages.

## 2. Run bootstrap

```bash
curl -fsSL https://raw.githubusercontent.com/jfrancolopez/dotfiles/refs/heads/main/scripts/bootstrap.sh | bash
```

Bootstrap clones or updates `~/dotfiles`, checks out `main` by default, applies the
ordered Stow layers, and links `scripts/dotfiles` to `~/.local/bin/dotfiles`.
It installs the bootstrap prerequisites (`git`, `stow`, `bash`, `curl`, `zsh`)
and Oh My Zsh before Stow runs.

On Omarchy, choose **1** once to back up all conflicting files and use
the repo versions, **2** to review packages, or **3** to skip conflicts
(default, also used without a terminal). Unresolved conflicts can stop
bootstrap before package installation. In a later `dotfiles update` or
`dotfiles apply`, **4** backs up this and all remaining conflicts.
Backups go under `~/.dotfiles-backup/YYYY-MM-DD-HHMMSS-PID/`.
Bootstrap selects [Zen](zen.md) as the default browser. It already runs
`dotfiles update`. No second update is needed after a successful run.

If the shell cannot find `dotfiles` after an interrupted bootstrap, use the
source checkout directly:

```bash
~/dotfiles/scripts/dotfiles status
~/dotfiles/scripts/dotfiles update --dry-run
```

## 3. Verify

```bash
exec zsh -l
```

In the new shell:

```bash
dotfiles status
dotfiles doctor
hyprctl configerrors
omarchy default browser
```

Expect `global`, `os-omarchy`, then `profile-<hostname>-omarchy`, a clean
Stow plan, no Hyprland errors and `zen`. If interrupted, review the plan
and run `dotfiles update`. For modified files, inspect `git diff` before
pulling. An optional AUR listing is expected.

The Keystroke launcher uses the Omarchy logo. Hover just left of Peripheral
services to reveal inactive indicators, including Night Light. Active status
and warning icons remain visible. Use Peripheral services to start KDE
Connect or Lan Mouse as needed; see [pairing](kvm-sharing.md).
In the Lan Mouse GUI, label verified fingerprints with the peer hostname.
Approve the system prompt for the peer's firewall rule when needed.

### PrusaSlicer

The personal `nox` profile installs the signed `prusa-slicer` package from
Arch Extra during bootstrap and restores it on `dotfiles update` if missing.
For a new personal workstation with a different hostname, include
`prusa-slicer` in `packages/profile-<hostname>-omarchy/pacman.txt`.

On other profiles, choose **Omarchy → Install → PrusaSlicer**.
The entry disappears once installed. Launch PrusaSlicer from the app launcher.
If you keep your own menu extension, use **Install → Package** and select
`prusa-slicer` or run `sudo pacman -S --needed extra/prusa-slicer`.

Avoid the AUR `prusa-slicer-git` development build. Its
`fix_num_constrexpr.patch` can fail in `prepare()` when upstream changes
`CMakeLists.txt`. A failed build does not need to be completed or removed
before installing the repository package.

**Settings on nox and lux:** With PrusaSlicer installed, quit it before
`dotfiles update` or `dotfiles apply`. Both restore the reviewed settings
from `stow/os-omarchy/prusaslicer/.config/dotfiles/prusaslicer/PrusaSlicer.ini`.
On lux the application itself remains optional. Accept the backup and merge
prompt for an existing profile. Backups are in `~/.dotfiles-backup/prusaslicer.*`.
Updates leave later local changes alone until the shared snapshot changes.

The snapshot enables Expert mode, Ender-3 Pro and Prusa MK3-family presets,
and the selected filaments. The default is MK3 / Generic PETG / 0.30mm DRAFT.
An active physical printer keeps its existing preset selection. Verify the
printer, nozzle, and material before slicing. Accounts, connections, paths,
and history stay in the local writable profile. Never commit the live INI.

## 4. Manual post-bootstrap steps

- **Zen:** launch once, quit completely, then run
  `dotfiles zen apply`. Reopen and check the left sidebar and `about:keyboard`.
  To save later changes, quit Zen and run `dotfiles zen save`.
  See [Zen settings and shortcut capture](zen.md).
- **Espanso (optional):** follow the [Wayland install steps](espanso.md#install-after-bootstrap).
  Review the `espanso-wayland` source build, initialize the two private YAML
  files, then start the stowed user service.
- **Lux:** follow the [Surface Pro 7 guide](profiles/lux.md) for the
  signed kernel repository, touch, pen and camera verification.
- **NOX:** the profile preserves native user files. See
  [NOX local configuration](omarchy-keybindings.md#nox-local-configuration).
- For Tailscale, start the daemon if needed (`sudo systemctl enable --now tailscaled`)
  and sign in with `sudo tailscale up`.
- Log in to Atuin manually: `atuin login -u <username> && atuin sync`; see
  [`atuin.md`](atuin.md).
- On FORNAX, enable the stowed Voxtype user service after bootstrap:
  `systemctl --user enable --now voxtype.service`. If the Omarchy Voxtype
  settings/meetings plugin link is missing after `voxtype-bin` installs:

  ```bash
  mkdir -p ~/.config/omarchy/plugins
  ln -s /usr/share/voxtype/omarchy-plugin/io.voxtype.settings \
    ~/.config/omarchy/plugins/io.voxtype.settings
  ```
- Restore private keys only from the encrypted recovery pack.
- Configure recovery email after keys are restored: `dotfiles recovery setup`.
- Keep passwords in Vaultwarden, never in Git.

Store the AGE recovery identity (`~/.config/age/recovery.txt`), the printed
`age1...` recipient, and the Gmail app password somewhere safer than the laptop.

## 5. GitHub SSH

For write access, use the guided setup after restoring any existing keys:

```bash
git config --file ~/.gitconfig.local user.name "Your Name"
git config --file ~/.gitconfig.local user.email "your-verified-github-email"
dotfiles git setup-ssh
git -C ~/dotfiles remote -v
git -C ~/dotfiles push --dry-run origin HEAD:main
```

## 6. New Machine Profile

Create `stow/profile-<hostname>-omarchy/` and matching `packages/` entries
for `pacman.txt` and `aur.txt`. Start with the Lux `omarchy/` bar package.
Review monitor scale, keyboard devices and packages for the new hardware
before adding overrides. Run `scripts/validate-profiles.sh` before pushing.
