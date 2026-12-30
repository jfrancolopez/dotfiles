# Espanso on Omarchy

This repository provides public Espanso templates and a user service:

```text
stow/os-omarchy/espanso/.config/espanso/config/default.yml.example
stow/os-omarchy/espanso/.config/espanso/match/base.yml.example
stow/os-omarchy/espanso-service/.config/systemd/user/espanso.service
```

## Install after bootstrap

1. Run `dotfiles status`. An optional AUR entry for `espanso-wayland` is
   expected. Check that `~/.config/espanso` is a real directory. If it is
   a symlink, follow the migration note below first.
2. Open Omarchy's AUR installer and search for **espanso-wayland**, or use
   Omarchy's existing Yay from a terminal:

   ```bash
   yay -S --needed espanso-wayland
   ```

   Review the PKGBUILD, dependencies and installation scripts before
   approving the build. The `espanso-wayland-bin` repackaged Debian binary
   crashed in Arch's wxGTK. This is the approved source-package exception;
   bootstrap never builds it automatically.
3. Restore your private YAML from backup or seed missing files from the
   examples. These commands skip files that already exist:

   ```bash
   cp --update=none ~/.config/espanso/config/default.yml.example ~/.config/espanso/config/default.yml
   cp --update=none ~/.config/espanso/match/base.yml.example ~/.config/espanso/match/base.yml
   ```

4. Use the stowed service. Skip `espanso service register`, which can
   replace the managed unit.

   ```bash
   systemctl --user daemon-reload
   systemctl --user enable --now espanso.service
   espanso status
   ```

   With the examples installed, type `:today` in a text editor and try
   **Ctrl+Alt+Space**. If expansion fails, check the service and Wayland
   permissions below. Later `dotfiles update` runs restart this service.

The Espanso GUI is optional. If you use it, verify the upstream prebuilt Arch
release separately; `dotfiles update` does not install or upgrade the GUI.

## Edit and sync snippets

Open **Espanso GUI** from the app launcher (or run `espanso-gui`). It edits the
same YAML files Espanso uses. Keep a real `~/.config/espanso` directory so GUI
edits stay private. If an older Stow setup linked the entire directory, copy
its contents to a private directory **before** updating the checkout, then
replace the directory link with that private copy. Never adopt those files
into the repository.

The GUI's **Ctrl+F** searches matches across the configuration.

To share a generic snippet publicly, review it and edit the public
`base.yml.example` explicitly. Use a private backup for personal snippets.

## Troubleshooting

`dotfiles update` enables and starts the managed `espanso.service` user unit.
It is ordered with the graphical session so the Wayland environment is ready.
Check it with:

```bash
systemctl --user status espanso.service
espanso status
journalctl --user -u espanso.service -n 30
```

The example `config/default.yml.example` avoids Omarchy's **Alt+Space**
dictation binding. Check `search_shortcut` in your private `default.yml`
if an older configuration conflicts.

## Wayland note

Espanso's Wayland backend is experimental. It reads keyboard events and injects
input through `/dev/input`; its AUR package sets the required
`CAP_DAC_OVERRIDE` permitted capability on the executable. This capability is
needed for Espanso's documented Wayland input setup; verify it after install
with:

```bash
getcap /usr/bin/espanso
```

Espanso uses the capability while opening its input devices and then drops it.
Review Espanso's [Wayland security notes](https://espanso.org/docs/install/linux/)
if you want more detail. Application-specific configurations are not supported
on Wayland, and connecting a new keyboard may require `espanso restart`.
