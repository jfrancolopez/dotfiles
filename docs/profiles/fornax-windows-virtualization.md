# FORNAX Windows Raw Disk Notes

Global Omarchy Windows VM creation, RDP, virt-manager, and libvirt setup are
documented in [`../omarchy-virtualization.md`](../omarchy-virtualization.md).

FORNAX has an existing Windows install on a separate internal NVMe disk. If that
install is used from a VM, choose raw disk mode manually in
`omarchy-windows-vm-create`. Raw disk mode is never automatic.

The shared `omarchy-windows-vm` launcher defaults to a domain named `windows`.
FORNAX's existing domain is named `guinds`; the profile setting in
`stow/profile-fornax-omarchy/dotfiles/.config/dotfiles/windows-vm.conf` makes
the launcher target the existing VM by default. Use
`omarchy-windows-vm console` to open its console, or `virsh -c qemu:///system
list --all` to check its libvirt name and state.

Before using the FORNAX Windows disk in a VM:

- Disable Windows Fast Startup.
- Do not hibernate Windows.
- Fully shut down Windows before booting the same install in a VM.
- Do not mount the Windows NTFS partition read/write in Linux while the VM uses the disk.
- Use the wizard's whole-disk `/dev/disk/by-id/...` option, not the `Windows-SSD`
  partition and not `/dev/nvme0n1`.
- Back up important data.

Identify stable disk paths:

```bash
lsblk -o NAME,SIZE,FSTYPE,LABEL,UUID,MOUNTPOINT
sudo blkid
ls -l /dev/disk/by-id/ | grep -i nvme
```

## Existing `guinds` VM: Missing CD-ROM ISO

The existing `guinds` VM may retain a VirtIO ISO path under `~/Downloads` even
after that ISO has been moved or deleted. QEMU then refuses to start the VM
before Windows boots. This is separate from the raw Windows disk.

Inspect the configured devices and confirm the raw disk still points to the
Windows disk's stable `/dev/disk/by-id/` path:

```bash
virsh -c qemu:///system domblklist guinds --details
virsh -c qemu:///system dumpxml guinds
```

If the CD-ROM source is missing, eject only that media from the persistent VM
definition. On the current `guinds` definition, the CD-ROM target is `sdb`;
check `domblklist` first in case the target has changed:

```bash
virsh -c qemu:///system change-media guinds sdb --eject --config
virsh -c qemu:///system domblklist guinds --details
```

This removes the stale virtual CD-ROM attachment, not the physical Windows
disk or any Windows data. Reattach a VirtIO ISO later through virt-manager if
you need its drivers. Before booting the raw Windows disk, ensure Windows was
fully shut down (not hibernated), Fast Startup is disabled, and no Windows
partition is mounted in Linux.

## `guinds` CPU Topology

FORNAX's `guinds` VM was configured with 8 vCPUs but no explicit topology,
which QEMU presented as 8 sockets with one core each. Windows editions have
socket limits. The VM now uses 1 socket, 8 cores, and 1 thread; this is a
performance-oriented adjustment, not a confirmed fix for Startup Repair.
Verify the persistent configuration with:

```bash
virsh -c qemu:///system dumpxml --inactive guinds
```

The `<vcpu>` count and `<cpu>` topology must agree. When changing topology,
shut down the guest cleanly first, save a local copy of the current XML, and
use `virsh -c qemu:///system edit guinds`. To undo the change, remove the
`<topology .../>` element from the `<cpu>` block while the VM is shut off.
Keep the existing firmware, NVRAM, TPM, disk bus, and disk path untouched;
hardware identity changes can prompt BitLocker recovery or Windows activation.
Do not commit TPM state, NVRAM, or private VM exports to Git.

## Existing `guinds` VM: No Graphical Display

If `virt-viewer` exits immediately and
`virsh -c qemu:///system domdisplay guinds` reports `No graphical display
found`, inspect the persistent VM definition:

```bash
virsh -c qemu:///system dumpxml --inactive guinds
```

SPICE configured with `<listen type='none'/>` has no viewer endpoint. Edit the
persistent definition with `virsh edit guinds` and change its graphics block
to listen only on localhost:

```xml
<graphics type='spice' autoport='yes'>
  <listen type='address' address='127.0.0.1'/>
  <image compression='off'/>
</graphics>
```

This keeps the console off the LAN. The change takes effect on the next VM
start: request a graceful guest shutdown with
`virsh -c qemu:///system shutdown guinds`, wait until
`virsh -c qemu:///system domstate guinds` reports `shut off`, then start it
again. Verify the endpoint with `virsh -c qemu:///system domdisplay guinds`;
open it with `virt-viewer --connect qemu:///system guinds` or virt-manager.
Do not force-stop a Windows guest merely because graceful shutdown takes time.

Native Windows boot remains the preferred path for gaming. Detecting the
Windows install on the second NVMe and adding it to the Omarchy boot menu is
covered in [`../omarchy-dualboot-windows.md`](../omarchy-dualboot-windows.md)
(`omarchy-windows-boot-detect`). GPU passthrough, Looking Glass, and VFIO GPU
configuration are not part of the default dotfiles workflow.
