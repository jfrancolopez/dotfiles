# lux — Surface Pro 7

## Surface Pro 7 rebuild

Lux uses the third-party **linux-surface** repository. Follow the
[upstream Arch instructions](https://github.com/linux-surface/linux-surface/wiki/Installation-and-Setup#arch)
to verify the signing key and add the signed repository. The observed
server is `https://pkg.surfacelinux.com/arch/`. Keep `linux-omarchy` and
its boot entry as a fallback. After normal system upgrades:

```bash
pacman -Si linux-surface linux-surface-headers iptsd
sudo pacman -S --needed linux-surface linux-surface-headers iptsd
bootctl list
```

Check that Omarchy's boot sync created both images before rebooting.
Select the Surface entry and confirm `uname -r` ends in `-surface`.
Omarchy installs the Type Cover initramfs drop-in
`/etc/mkinitcpio.conf.d/surface_device_modules.conf`. IPTSd starts per
device. No fixed hidraw device number or boot default belongs in Git.

The Lux package layer installs the libcamera tools, IPA, PipeWire bridge
and V4L utilities even without the third-party repository. After login:

```bash
systemctl list-units 'iptsd@*'
cam -l
wpctl status
```

Expect an active IPTSd instance, front and back cameras and an OV7251
sensor. Check touch, pen and video in a local preview. Enumeration alone
doesn't verify video quality. Lux also had `v4l2loopback-dkms` and
`v4l2loopback-utils` installed, with no persistent bridge found. Keep
these optional: DKMS builds modules and a virtual camera needs a producer.
If the new kernel fails, select the stock Omarchy entry at boot.

## Verify and recover

```bash
dotfiles status
hyprctl reload
hyprctl configerrors
hyprctl monitors
hyprctl devices
```

Expect `profile-lux-omarchy`, no config errors, and `eDP-1` at 2736×1824
and scale 2. Check Wi-Fi, Bluetooth, audio and suspend/resume. Physical Alt acts as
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
