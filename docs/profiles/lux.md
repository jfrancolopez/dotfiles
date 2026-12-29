# lux — Surface Pro 7

## Before bootstrap

The initial Omarchy 4.6.3-1 install already booted a `-surface` kernel and
exposed IPTS and iptsd touch and stylus devices. On a rebuild, verify these
separately. This profile does not install drivers or change the bootloader.

```bash
hostname -s
uname -r
hyprctl monitors
hyprctl devices
hyprctl configerrors
```

Confirm `lux`, `eDP-1` at 2736×1824 and scale 2, and the Type Cover touchpad.
Test Wi-Fi, Bluetooth, audio, touch, cover detach/reattach, lock and
suspend/resume before changing anything. Save work before testing suspend.
Record any failures for comparison after setup.

Once the profile is on `main`, check the published files from a fresh home:

```bash
git clone https://github.com/jfrancolopez/dotfiles.git ~/dotfiles
cd ~/dotfiles
test -f stow/profile-lux-omarchy/hyprland/.config/hypr/monitors.lua
scripts/dotfiles status
```

Stop if the file is missing or the layers aren't `global`, `os-omarchy`,
`profile-lux-omarchy`. If Stow is installed, preview with
`scripts/dotfiles apply --dry-run`. Review conflicts, especially any existing
`monitors.lua` or `shell.json` customizations. Follow the
[bootstrap instructions](../first-time-setup.md#2-run-bootstrap) and choose
the backup option for conflicts.

## Verify and recover

```bash
dotfiles status
hyprctl reload
hyprctl configerrors
hyprctl monitors
```

Expect no config errors. Repeat the hardware checks. Physical Alt acts as
Super and physical Super acts as Alt only on the Type Cover. Check both
after reattaching it. The profile keeps Omarchy's power management, adds touchpad
preferences and uses automatic external monitor scaling. It adds no rotation
daemon. Saved Omarchy display choices can override the initial scale.
See [pairing with nox](../kvm-sharing.md#lux-and-nox) for keyboard and mouse sharing.

If the desktop fails, switch to a TTY (Ctrl+Alt+F3) and log in. Inspect
`~/.dotfiles-backup/` for the bootstrap timestamp. For each affected path,
verify the destination with `readlink -f`, unlink only the corresponding
Stow symlink, and copy the matching backup back into place. For a newly
added `~/.config/hypr/profile.lua` with no previous file, unlinking the
lux symlink is sufficient. Log back into the desktop and repeat the checks.
