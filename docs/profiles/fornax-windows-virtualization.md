# FORNAX Windows Raw Disk Notes

Global Omarchy Windows VM creation, RDP, virt-manager, and libvirt setup are
documented in [`../omarchy-virtualization.md`](../omarchy-virtualization.md).

FORNAX has an existing Windows install on a separate internal NVMe disk. If that
install is used from a VM, choose raw disk mode manually in
`omarchy-windows-vm-create`. Raw disk mode is never automatic.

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

Native Windows boot remains the preferred path for gaming. Detecting the
Windows install on the second NVMe and adding it to the Omarchy boot menu is
covered in [`../omarchy-dualboot-windows.md`](../omarchy-dualboot-windows.md)
(`omarchy-windows-boot-detect`). GPU passthrough, Looking Glass, and VFIO GPU
configuration are not part of the default dotfiles workflow.
