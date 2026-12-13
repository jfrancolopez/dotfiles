# Espanso on Omarchy

This repository provides public Espanso templates and a user service:

```text
stow/os-omarchy/espanso/.config/espanso/config/default.yml.example
stow/os-omarchy/espanso/.config/espanso/match/base.yml.example
stow/os-omarchy/espanso-service/.config/systemd/user/espanso.service
```

Install `espanso-wayland` separately, after approving the source build. This package
is built from source against Arch's libraries: the prebuilt
`espanso-wayland-bin` package is a repackaged Debian binary and crashed in
Arch's wxGTK during startup on this machine. The source build is documented as
a package-policy exception in the validation allowlist.

The Espanso GUI is optional. If you use it, verify the upstream prebuilt Arch
release separately; `dotfiles update` does not install or upgrade the GUI.

## Edit and sync snippets

Open **Espanso GUI** from the app launcher (or run `espanso-gui`). It edits the
same YAML files Espanso uses. Keep a real `~/.config/espanso` directory so GUI
edits stay private. If an older Stow setup linked the entire directory, copy
its contents to a private directory **before** updating the checkout, then
replace the directory link with that private copy. Never adopt those files
into the repository.

For a new setup, copy `default.yml.example` to `config/default.yml` and
`base.yml.example` to `match/base.yml` under the real Espanso config directory.

The GUI appears as **Espanso GUI** in the app launcher. Espanso does not provide
a working Linux tray/menubar icon; use **Ctrl+Alt+Space** for its quick-insert
search palette. The GUI's **Ctrl+F** searches matches across the configuration.

To share a generic snippet publicly, review it and edit the public
`base.yml.example` explicitly. Use a private backup for personal snippets.

## Start and search

`dotfiles update` enables and starts the managed `espanso.service` user unit.
It is ordered with the graphical session so the Wayland environment is ready.
Check it with:

```bash
systemctl --user status espanso.service
espanso status
journalctl --user -u espanso.service -n 30
```

Espanso's quick-insert search palette uses **Ctrl+Alt+Space**. Omarchy already
uses **Alt+Space** for dictation, so the default Espanso shortcut is overridden
in the shared `config/default.yml`.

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
