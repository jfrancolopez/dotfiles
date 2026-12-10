# Espanso on Omarchy

All Omarchy machines use the same Espanso configuration, managed as real files
in this repository:

```text
stow/os-omarchy/espanso/.config/espanso/config/default.yml
stow/os-omarchy/espanso/.config/espanso/match/base.yml
stow/os-omarchy/espanso-service/.config/systemd/user/espanso.service
```

The shared package layer installs `espanso-wayland` from the AUR. This package
is built from source against Arch's libraries: the prebuilt
`espanso-wayland-bin` package is a repackaged Debian binary and crashed in
Arch's wxGTK during startup on this machine. The source build is documented as
a package-policy exception in the validation allowlist.

The Espanso GUI is installed from its upstream prebuilt Arch release package,
not the unrelated source-built AUR package named `espanso-gui`. `dotfiles
update` checks the latest stable GUI release and verifies its SHA-256 digest
before installing or updating it. Its application launcher is provided by
that package.

## Edit and sync snippets

Open **Espanso GUI** from the app launcher (or run `espanso-gui`). It edits the
same YAML files Espanso uses; the GUI does not maintain a separate database.
Stow links the entire `~/.config/espanso` directory to the repo, so saving a
new match, creating a new YAML file, or changing text in the GUI writes directly
to `~/dotfiles`. `dotfiles apply` is not needed after editing.
If you already have local Espanso files on a machine, use the Stow conflict
wizard to back them up or adopt them; extra files must be moved into the
repository folder before the whole-directory link can be created.

The GUI appears as **Espanso GUI** in the app launcher. Espanso does not provide
a working Linux tray/menubar icon; use **Ctrl+Alt+Space** for its quick-insert
search palette. The GUI's **Ctrl+F** searches matches across the configuration.

To sync a change to the other machines:

1. On the machine where you edited, review `git status`, then add, commit, and
   push the changed Espanso file(s) to the dotfiles repo.
2. On each other machine, run `dotfiles update` to pull and apply the change.

Git does not auto-commit or push GUI edits. Commit before moving between
machines; simultaneous edits to the same YAML file need to be resolved like
other Git changes.

For hand-editing, put shared matches in
`stow/os-omarchy/espanso/.config/espanso/match/`. Espanso watches config changes
and reloads them automatically. The starter `base.yml` includes date/time,
clipboard, and text snippets.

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
