# Omarchy Dockurr Windows VM

## Purpose

Omarchy's built-in Windows VM uses the `dockurr/windows` container and connects
over RDP. This workflow keeps the Windows installation and data in the existing
Dockurr storage volume while improving FreeRDP quality, text clarity, scrolling,
window animation smoothness, and perceived responsiveness.

This is separate from the libvirt workflow in
[`omarchy-virtualization.md`](omarchy-virtualization.md). Use this document only
for the Omarchy-provided Dockurr container under `~/.config/windows/`.

## Managed Files

The reusable Dockurr launcher lives in the Omarchy stow layer:

```text
stow/os-omarchy/windows-dockurr/.local/bin/omarchy-windows-dockurr-rdp
stow/os-omarchy/windows-dockurr/.local/bin/omarchy-windows-dockurr-select
stow/os-omarchy/windows-dockurr/.local/share/applications/windows-vm.desktop
stow/os-omarchy/windows-dockurr/.local/share/applications/windows-vm-device-selector.desktop
```

After `dotfiles apply`, these appear as:

```text
~/.local/bin/omarchy-windows-dockurr-rdp
~/.local/bin/omarchy-windows-dockurr-select
~/.local/share/applications/windows-vm.desktop
~/.local/share/applications/windows-vm-device-selector.desktop
```

The desktop entry intentionally uses the user-owned wrapper instead of editing
the packaged `/usr/bin/omarchy-windows-vm` command.

## Local Files Not In Git

Omarchy 4.0.2 and later protect the live Compose file at:

```text
/var/lib/omarchy/windows/docker-compose.yml
```

It is root-owned and must not be edited or copied into Git. RDP credentials remain
in the private per-user `~/.config/windows/credentials` file.

The persistent Windows data is also local and must not be committed:

```text
~/.windows
~/Windows
```

## First-Time Use On A New Omarchy Machine

Install or create the Omarchy Windows VM through Omarchy first:

```bash
omarchy-windows-vm install
```

Then apply dotfiles:

```bash
dotfiles apply
```

The wrapper starts the VM through Omarchy's protected privileged action. It does
not require membership in the root-equivalent `docker` group and does not modify
the root-owned Compose file. Before startup it explicitly clears inherited
setgid bits and normalizes `~/.windows` and `~/Windows` to mode `0700`, which
Omarchy's protected bind-mount helper requires when recreating its mount anchors
after a reboot.

## RDP Wrapper

Launch Windows from the app menu entry named `Windows`, or run:

```bash
omarchy-windows-dockurr-rdp launch --keep-alive
```

The app menu entry uses `--keep-alive` by default. Closing the RDP client does
not stop the Docker Windows VM; shut down from inside the Windows Start menu
when you intentionally want to stop Windows.

For a one-off session where closing RDP should stop the VM, run:

```bash
omarchy-windows-dockurr-rdp launch
```

`Super+W` is passed to the focused application, while `Ctrl+Shift+W` uses the
tab-aware close helper for the Dockurr FreeRDP window (`xfreerdp` titled
`Windows VM - Omarchy`). `Super+Q` uses Hyprland's native global close
dispatcher and closes the FreeRDP client only; the `--keep-alive` wrapper
leaves the Windows VM running.

The wrapper starts the existing container if needed, waits for an authenticated
RDP probe instead of a container log message, then connects with `xfreerdp3`
using supported FreeRDP 3 options:

```text
+dynamic-resolution
/bpp:32
/network:auto
/gfx:AVC444:on,AVC420:on,progressive:on,small-cache:on,frame-ack:on
/cache:bitmap:on,glyph:on,offscreen:on,persist
+aero
+window-drag
+menu-anims
/sound
/microphone
/clipboard
/auth-pkg-list:!kerberos
```

It passes arguments through FreeRDP `/args-from:stdin` so the password is not
shown in the process list.

## Redirect Camera, Microphone, Or USB

Install just the Windows launchers from the repository, even if another
dotfiles package has a stow conflict:

```bash
cd ~/dotfiles
stow --dir="$PWD/stow/os-omarchy" --target="$HOME" windows-dockurr
command -v omarchy-windows-dockurr-select
```

**For a USB device:**

1. Plug the device into Linux. If Windows is already open over RDP, close the
   RDP window and leave Windows running.
2. Search the app launcher for **Windows (choose devices)** and choose
   **USB device**, or go straight to the USB list with
   `omarchy-windows-dockurr-select --usb`.
3. Pick the device and check Device Manager or the Windows app that uses it.
   To select a different device, close the RDP window and run the selector
   again. The selector keeps the VM running by default.

**For the WB3023:** Choose **Camera + microphone**, or run
`omarchy-windows-dockurr-select --meeting`, then select the WB3023 in both
lists. This uses the camera and audio channels instead of claiming the whole
USB device.

The underlying launcher also accepts explicit device arguments:

```bash
omarchy-windows-dockurr-rdp launch --keep-alive \
  --camera-device usb-0000:80:14.0-6 \
  --microphone-device alsa_input.usb-Wistron_Tech._Inc._Dell_Webcam_WB3023_JP1P245B004L-02.analog-stereo
```

The generic USB picker uses FreeRDP's MS-RDPEUSB channel. It lists connected
devices without limiting the list to cameras and microphones. The Linux user
needs read/write access to the device's `/dev/bus/usb/...` node, and the Windows
RDP session must support USB redirection. Seeing a device in the picker does
not guarantee Windows can use it. When redirection succeeds, Linux may lose
access to the device during that RDP session; use a spare device to test
keyboards and mice. The USB picker leaves the separate RDP microphone channel
off.

For direct USB selection, the wrapper accepts `--usb-address BUS:DEV` using
the decimal values from `lsusb`, or `--usb-device VID:PID`. Repeat the same
option to request more than one device. For a USB drive where you only need
files, copy them into the existing `~/Windows` shared folder.

Do not add `-device usb-host` to the protected Compose file for this workflow.
Dockurr's static USB passthrough requires a container restart and Omarchy
intentionally keeps that Compose file root-owned. Dynamic QEMU USB hot-plugging
is not currently exposed by the Omarchy command.

If glyph caching causes visual artifacts, edit the stowed wrapper and remove
`glyph:on` from the `/cache:` option, then run `dotfiles apply`.

## Validate FreeRDP Capabilities

Before adding or changing RDP flags, inspect the installed client:

```bash
xfreerdp3 /version
xfreerdp3 /help
xfreerdp3 /buildconfig
```

Use only options listed by the installed client. Do not add deprecated RemoteFX
flags or unsupported display options.

## Verify Runtime State

Check the VM through Omarchy:

```bash
omarchy-windows-vm status
```

Check RDP reachability:

```bash
nc -zv 127.0.0.1 3389
```

## Rollback

To stop using the stowed launcher wrapper on one machine:

```bash
stow --dir=~/dotfiles/stow/os-omarchy --target=$HOME --delete windows-dockurr
```

The packaged launcher remains at `/usr/bin/omarchy-windows-vm`; run it directly
or reinstall the `omarchy` package if it is missing.

## Safety Rules

- Do not bypass `/usr/bin/omarchy-windows-vm` with direct Docker commands.
- Do not change `VERSION`, storage volumes, credentials, or networking unless
  fixing a specific problem.
- Do not reinstall or recreate the VM for graphics tuning.
- Do not attempt VirGL, `virtio-gpu-gl`, QXL, GPU passthrough, or arbitrary QEMU
  display arguments for this Dockurr workflow.
- Do not install random GPU drivers inside Windows. The guest does not have a
  passed-through physical GPU.

## Windows-Side Visual Settings

Inside Windows, open **Adjust the appearance and performance of Windows**.

Recommended custom balance:

- Disable animations, fades, transparency, and unnecessary shadows.
- Keep `Smooth edges of screen fonts` enabled.
- Use custom visual effects instead of disabling everything globally.
- Confirm the RDP display resolution matches the Linux display.
- Avoid random GPU driver installers; this VM uses virtual display hardware.

These settings reduce perceived lag while preserving text clarity.
