# FORNAX Windows Raw Disk Notes

Global Omarchy Windows VM creation, RDP, virt-manager, and libvirt setup are
documented in [`../omarchy-virtualization.md`](../omarchy-virtualization.md).

FORNAX has an existing Windows install on a separate internal NVMe disk.
`guinds` is a manually defined raw-disk VM; do not recreate it with
`omarchy-windows-vm-create`, whose generic raw-disk path uses SATA. Raw disk
mode in the generic wizard is never automatic.

The shared `omarchy-windows-vm` launcher defaults to a domain named `windows`.
FORNAX's profile targets `guinds`. The **Windows VM** application-menu entry
starts a stopped VM and opens a standalone `virt-viewer` console; if it is
already running, it opens the console without creating a duplicate viewer.
Startup errors are reported through desktop notifications. It uses a
fail-closed raw-disk preflight; run `omarchy-windows-vm preflight` to check
without starting it. The guard applies to this launcher, not direct manual
starts through `virsh` or virt-manager.

Before using the FORNAX Windows disk in a VM:

- Disable Windows Fast Startup.
- Do not hibernate Windows.
- Fully shut down Windows before booting the same install in a VM.
- Do not mount the Windows NTFS partition read/write in Linux while the VM uses the disk.
- Use the configured whole-disk `/dev/disk/by-id/...` path, not a partition or
  an unstable `/dev/nvme0n1` name.
- Do not boot native Windows while the VM is running, and do not start the VM
  while native Windows or any Windows partition is active.
- Back up important data.

## Host Reinstall / Disk Format

The Windows guest's physical NVMe and FORNAX's encrypted Omarchy root are two
separate internal drives of the same model. The Windows drive is passed
directly to `guinds`; the VM definition, EFI NVRAM, and TPM state remain on the
Linux root drive. Device names such as `/dev/nvme0n1` can change, so identify
the intended target by its stable `/dev/disk/by-id/` link and verify it before
formatting.

If preserving `guinds`, shut Windows down cleanly and copy the current
persistent domain XML, `/var/lib/libvirt/qemu/nvram/guinds_VARS.fd`, and the
libvirt `swtpm` state to encrypted external storage before reinstalling. Keep
the XML and firmware/TPM state together; none of these host-side files are
included in dotfiles or the recovery pack. The XML backups under
`~/.local/state/libvirt/` are only on the laptop until copied elsewhere. Do not
put NVRAM, TPM state, or private VM exports in Git.

## Replicate the Configuration on Another Omarchy Host

The reusable configuration lives in the shared launcher
`stow/os-omarchy/scripts/.local/bin/omarchy-windows-vm`, the Omarchy VM package
list, and the FORNAX runbook. The FORNAX-specific launcher values live in
`stow/profile-fornax-omarchy/dotfiles/.config/dotfiles/windows-vm.conf`.

The current guest's hardware baseline is:

| Part | `guinds` setting |
|---|---|
| Machine / firmware | Q35, OVMF UEFI, Secure Boot enabled |
| CPU / memory | Host-passthrough, guest VMX disabled, 8 vCPUs (1 socket × 8 cores × 1 thread), 16 GiB |
| Windows disk | One direct raw block disk, presented on the NVMe bus; no image or overlay |
| TPM | TPM 2.0 emulator, `tpm-tis` model |
| Display | QXL (`ram=262144`, `vram=262144`, `vgamem=65536` KiB); SPICE listens on `127.0.0.1` |
| Network | One RTL8139 NIC on libvirt's `default` NAT network |
| SPICE channels | Agent channel `com.redhat.spice.0` and WebDAV port `org.spice-space.webdav.0` |
| Host folder share | `virt-viewer --spice-shared-dir`; choose a dedicated owner-only directory and enable sharing in viewer preferences |

The profile also records the FORNAX disk's stable by-id path, serial and EFI
PARTUUID, plus the VM UUID, MAC address, OVMF/NVRAM paths, and preflight
expectations. Those values identify this specific host and Windows installation;
they are not generic defaults. On another computer, create that computer's
`profile-<hostname>-omarchy` layer and set its actual disk identity and local
firmware/NVRAM path in its own `windows-vm.conf`. Never copy these identity
values blindly or use unstable `/dev/nvmeNn1` names.

For a new host, install the packages from `packages/os-omarchy/pacman.txt`,
run `omarchy-libvirt-setup`, and follow the raw-disk safety checks in this
runbook. The generic `omarchy-windows-vm-create` wizard is for new VMs and its
raw-disk mode uses SATA; it does not reproduce this NVMe configuration. If
moving this same Windows installation, only attach its raw disk to one host at
a time and preserve the domain identity, EFI NVRAM, and TPM state together.
Changing the TPM or hardware identity can trigger BitLocker recovery or
Windows activation. For an independent Windows installation, use new VM
identity values and follow the guest's normal driver-install path instead.

The live libvirt XML is intentionally not tracked: it contains host paths and
is coupled to private NVRAM/TPM state. The settings above and the guarded
FORNAX profile are the Git source of truth; keep any XML export needed to move
the existing VM in encrypted external storage.

## Root Cause And Known-Working Guest Configuration

The boot investigation found `INACCESSIBLE_BOOT_DEVICE (0x7B)` after guest VMX
was disabled. In native Windows, the `stornvme` service had `Start=0`, but
`HKLM\SYSTEM\CurrentControlSet\Services\stornvme\StartOverride` contained
DWORD `2=3`. Removing that override in the protected experiment allowed
Windows to boot; the same preparation was then applied to native Windows.
Windows hibernation was disabled with `powercfg /h off`.

The verified permanent definition uses:

- Direct raw access to the physical SSD, emulated NVMe storage (not SATA, a
  qcow2 image, or an experimental overlay).
- Host-passthrough CPU, with guest VMX disabled; 8 vCPUs as 1 socket × 8 cores
  × 1 thread; 16 GiB RAM; Q35.
- Existing OVMF Secure Boot, NVRAM, UUID, TPM 2.0 `tpm-tis`, and network MAC.
- SPICE bound only to `127.0.0.1`, QXL video, and the existing RTL8139 NIC.
- No VM autostart and no managed-save image.

The successful setup was a combination. SATA, NVMe alone, and disabling
`vmx-mbec` alone did not fix the earlier boot issue; do not document any one
of these as an independently proven fix.

**Persistent-definition status, verified 2026-12-10:** the verified
`raw-working.xml` is the permanent `guinds` definition. With Windows shut off,
QXL memory was raised to `ram=262144`, `vram=262144`, and `vgamem=65536`
(256/256/64 MiB). Before defining the video-only change, the persistent XML
was backed up outside Git at
`~/.local/state/libvirt/guinds-before-qxl-memory-20261210-145240.xml` (mode
600). Reinspection confirmed the UUID, direct raw disk path and NVMe bus,
host-passthrough CPU with VMX disabled, 16 GiB RAM, OVMF Secure Boot and
existing NVRAM path, TPM 2.0 `tpm-tis` emulator, NIC MAC/model/network, and
localhost-only SPICE were preserved. The domain is shut off, autostart is
disabled, no managed-save image exists, and `omarchy-windows-vm preflight`
passed against the physical disk serial and EFI PARTUUID while the VM was off.
A later console smoke test started the VM; it is currently running with
autostart still disabled and no managed-save image. Do not redefine the domain
or alter its non-display devices, recreate the TPM, or replace NVRAM.

For any separately approved future XML change, first shut Windows down, save
the current XML outside Git with mode 600, inspect the proposed change, and
preserve UUID, disk, NVRAM, TPM, CPU, and network identity. Do not use an old
overlay or use `virsh destroy` as a routine shutdown.

### Native Windows Registry Preparation And Rollback

The native preparation already applied was to remove
`HKLM\SYSTEM\CurrentControlSet\Services\stornvme\StartOverride`. The saved
backup `C:\fornax-stornvme-before.hiv` contains a hive of the
`stornvme` service key (`HKLM\SYSTEM\CurrentControlSet\Services\stornvme`),
not the whole SYSTEM hive. Keep it outside Git. To inspect the current state
in an elevated PowerShell:

```powershell
Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Services\stornvme' |
  Select-Object Start
Test-Path 'HKLM:\SYSTEM\CurrentControlSet\Services\stornvme\StartOverride'
```

For rollback, load that service-key hive under a temporary HKLM name, validate
`Start=0` and `StartOverride` DWORD `2=3`, then restore only that DWORD to the
live key. Do not load or replace the whole SYSTEM hive. The opt-in rollback
branch below follows this layout; if the saved file will not load or lacks the
expected values, stop.

## Windows Display And SPICE Integration

The persistent XML has QXL, a `virtio-serial` controller, a SPICE agent channel,
and localhost-only SPICE. Windows-side verification reported 2026-12-10:

- Red Hat QXL controller is OK, driver `10.0.0.21000`; Generic Monitor
  `QXL0001` is OK.
- VirtIO Serial Driver and VirtIO Balloon Driver are OK.
- `spice-agent` is running; `vdagent` and `vdservice` are running; the SPICE
  channel is connected.
- Windows was gracefully shut down after verification.

Do not reinstall any guest drivers. The existing driver installation is
verified; the installation block below is retained for recovery/reference only.
The official
[standalone QXL-WDDM-DOD MSI](https://www.spice-space.org/download/windows/qxl-wddm-dod/qxl-wddm-dod-0.21/QxlWddmDod_0.21.0.0_x64.msi)
and signed
[SPICE vdagent MSI](https://github.com/nefarius/vd_agent/releases/download/v0.13.0/spice-vdagent-x64-0.13.0.msi)
are retained outside the guest as recovery/reference packages.
The official vdagent 0.10 MSI is unsigned and is not used. Instead use the
signed MSI from the community-maintained
[Nefarius SPICE agent fork](https://github.com/nefarius/vd_agent), which
continues the abandoned Windows agent and documents signed releases and
Windows 11 SPICE-guest testing. This is not Red Hat/SPICE-vendor support; the
PowerShell block requires Windows Authenticode status `Valid` for both MSI
packages. The standalone installers avoid the bundled SPICE tools package,
which stages storage and other unrelated VirtIO drivers.

The x64 QXL, signed agent, and VirtIO-Win files were saved outside Git at:

```text
~/VirtualMachines/guinds/guest-tools/QxlWddmDod_0.21.0.0_x64.msi
~/VirtualMachines/guinds/guest-tools/spice-vdagent-x64-0.13.0.msi
~/VirtualMachines/guinds/guest-tools/virtio-win-0.1.302.iso
```

Their SHA-256 hashes are:

```text
cdc3031a30bbab2c22d0ee211a1ede49cd809ff3b208f7fdd07f5108b0b4c52b  QxlWddmDod_0.21.0.0_x64.msi
01ece947b86b83c7f777ef9548b4bc61cfd783d0bd2ed99160cdee77686b62de  spice-vdagent-x64-0.13.0.msi
303f7ae40dad495d6ae474fdc571df58958a4dbc5c37a522d80f9a203867949d  virtio-win-0.1.302.iso
```

The Nefarius
[v0.13.0 release](https://github.com/nefarius/vd_agent/releases/tag/v0.13.0)
publishes the MSI and matching `.sha256`; its release workflow verifies the
MSI and binaries with Authenticode. The installer ships the SPICE agent
executables only; vioserial is already installed separately. The SPICE project
does not establish Windows 11 support for its QXL driver: its
maintainer [said Windows 11 compatibility was expected but untested](https://lists.freedesktop.org/archives/spice-devel/2022-September/052716.html),
and the VirtIO-Win ISO has no Windows 11 QXL DOD folder. The guest has now
reported the QXL controller and monitor as OK, but upstream Windows 11 support
is still not established. The persistent QXL model now has 256 MiB RAM,
256 MiB VRAM, and 64 MiB VGA memory; no other VM hardware was changed.

The FORNAX profile opts into `virt-viewer` through XWayland with
`GDK_BACKEND=x11`, `GDK_SCALE=1`, `GDK_DPI_SCALE=1`, and
`--auto-resize always`, without forcing fullscreen. Its Hyprland rule floats
the standalone XWayland viewer on Samsung `DP-1`; this window-only rule does
not set host monitor mode, position, or scale, and it does not affect other
profiles. SPICE clipboard sharing is enabled by default in SPICE-GTK
([reference](https://www.spice-space.org/api/spice-gtk/SpiceGtkSession.html));
the VM has no clipboard-disable setting. With the viewer open, use normal
`Ctrl+C`/`Ctrl+V` in either direction. The SPICE agent channel is connected
and the Windows agent was verified running, so no additional host tool, guest
driver, or XML change should be needed. Test with harmless text first;
clipboard contents can be shared automatically while the viewer is connected,
so avoid copying secrets unless intended.

The remaining manual check is interactive guest resize and clipboard in both
directions. Start at 2560x1440; try the Samsung's 3840x2160 mode only if Windows
exposes it and it remains stable.
Do not run any all-in-one VirtIO/guest-tools installer or install
`viostor`/`vioscsi` on this raw-disk VM.

### SPICE WebDAV Folder Share

The dedicated host share is
`~/VirtualMachines/guinds/shared` (owner-only mode `700`). The FORNAX profile
passes it to `virt-viewer` with `--spice-shared-dir`; this selects the directory
but does not enable sharing by itself. In the standalone viewer, open **File →
Preferences**, enable **Share folder**, and leave **Read only** unchecked for
the requested read/write access. The preference may need to be enabled again
for a new viewer session.

The persistent `guinds` definition has one additional SPICE port channel:
`org.spice-space.webdav.0`. It was added while Windows was shut off and changes
nothing else in the VM definition. The pre-change XML is kept outside Git at
`~/.local/state/libvirt/guinds-before-webdav-channel-20261210-170610.xml`
(mode 600).

Windows also needs the official x64 `spice-webdavd` 2.4 service installed; this
is separate from guest drivers and does not require reinstalling any. Its MSI
SHA-256 is
`f278c17fca6b129eb5c9a46b8634af2ecfaf3bca8903eb9a5c7874f0e45f82b9`.
The published detached signature verifies under key fingerprint
`206D 3B35 2F56 6F3B 0E65 72E9 97D9 123D E37A 484F`; GPG reports a good
signature but the key has not been independently certified here. Confirm the
hash before installing, and install only this WebDAV MSI—not the bundled
SPICE/VirtIO guest-tools package. After installation, test both directions
using harmless files in the dedicated share. Treat anything placed there as
available to the Windows guest while sharing is enabled. Do not consider the
share fully operational until the Windows service is installed and both
read/write directions have been tested.

The fallback candidate is the signed VirtIO GPU DOD driver (`viogpudo`) from
the [VirtIO-Win Windows driver repository](https://github.com/virtio-win/kvm-guest-drivers-windows);
the packaging workflow is in
[virtio-win-pkg-scripts](https://github.com/virtio-win/virtio-win-pkg-scripts).
The locally downloaded official `0.1.302` ISO is outside Git:

```text
~/VirtualMachines/guinds/guest-tools/virtio-win-0.1.302.iso
```

Source:
<https://fedorapeople.org/groups/virt/virtio-win/direct-downloads/archive-virtio/virtio-win-0.1.302-1/virtio-win-0.1.302.iso>

The ISO's SHA-256 is
`303f7ae40dad495d6ae474fdc571df58958a4dbc5c37a522d80f9a203867949d`.

It contains `viogpudo/w11/amd64/viogpudo.inf` and the resolution helper
executables. Upstream packaging documents Microsoft attestation signatures for
Windows 10+ drivers ([signing policy](https://github.com/virtio-win/virtio-win-pkg-scripts#readme)),
but this candidate has not been installed or tested on this guest. It requires
a deliberate QXL→VirtIO-GPU XML change while the guest is shut off; do not make
that change until QXL has been evaluated, the XML backup is available, and a
rollback path is prepared. Preserve the storage, network, CPU, TPM, NVRAM, and
SPICE settings. Recent Windows 11/QEMU reports include
[display-driver black screens](https://github.com/virtio-win/kvm-guest-drivers-windows/issues/1102),
so this is a test candidate, not a guaranteed upgrade.

### One Elevated PowerShell Block (Recovery Only)

The guest drivers are already installed and verified. **Do not run this block
on the current Windows installation.** If a future recovery is separately
needed, run it in elevated PowerShell **inside Windows**. It verifies pinned
hashes and requires valid Authenticode signatures before installing signed
QXL and SPICE-agent MSIs, plus only the signed W11 `vioser.inf` from the
VirtIO-Win ISO. It never installs VirtIO storage drivers. Set
`$RestoreStornvmeOverride = $true` only to restore the saved pre-change DWORD
instead; that branch does not install guest tools or alter other registry keys.

```powershell
$ErrorActionPreference = 'Stop'
$RestoreStornvmeOverride = $false
$RegistryBackup = 'C:\fornax-stornvme-before.hiv'

$principal = [Security.Principal.WindowsPrincipal]::new(
  [Security.Principal.WindowsIdentity]::GetCurrent()
)
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
  throw 'Run this block from an elevated PowerShell session.'
}

if ($RestoreStornvmeOverride) {
  if (-not (Test-Path -LiteralPath $RegistryBackup)) {
    throw "Registry backup not found: $RegistryBackup"
  }
  $mountName = 'HKLM\FornaxStornvmeRollback'
  & reg.exe load $mountName $RegistryBackup
  if ($LASTEXITCODE -ne 0) { throw 'Could not load the saved stornvme service-key hive; no rollback was made.' }
  try {
    $hive = 'Registry::HKEY_LOCAL_MACHINE\FornaxStornvmeRollback'
    $savedStart = (Get-ItemProperty -LiteralPath $hive -Name Start).Start
    if ([int]$savedStart -ne 0) {
      throw "Saved stornvme Start value is not the expected DWORD 0; found $savedStart"
    }
    $savedKey = "$hive\StartOverride"
    $savedValue = (Get-ItemProperty -LiteralPath $savedKey -Name '2').'2'
    if ([int]$savedValue -ne 3) {
      throw "Saved StartOverride value is not the expected DWORD 3; found $savedValue"
    }
    $liveKey = 'Registry::HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Services\stornvme\StartOverride'
    New-Item -Path $liveKey -Force | Out-Null
    New-ItemProperty -Path $liveKey -Name '2' -PropertyType DWord `
      -Value ([int]$savedValue) -Force | Out-Null
    'Restored stornvme StartOverride DWORD 2=3. Reboot Windows normally to test.'
  }
  finally {
    [GC]::Collect()
    & reg.exe unload $mountName
    if ($LASTEXITCODE -ne 0) { Write-Warning 'Could not unload the temporary rollback hive.' }
  }
}
else {
  $stornvme = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Services\stornvme'
  if ($stornvme.Start -ne 0) { throw "Unexpected stornvme Start value: $($stornvme.Start)" }
  if (Test-Path 'HKLM:\SYSTEM\CurrentControlSet\Services\stornvme\StartOverride') {
    throw 'stornvme StartOverride still exists; stop and inspect the Windows preparation.'
  }
  powercfg.exe /h off
  if ($LASTEXITCODE -ne 0) { throw 'Could not disable Windows hibernation.' }

  $directory = Join-Path $env:ProgramData 'guinds\guest-tools'
  New-Item -ItemType Directory -Path $directory -Force | Out-Null
  function Get-PinnedDownload {
    param(
      [Parameter(Mandatory)][string]$Uri,
      [Parameter(Mandatory)][string]$Path,
      [Parameter(Mandatory)][string]$Sha256
    )
    if (Test-Path -LiteralPath $Path) {
      $existingHash = (Get-FileHash -Algorithm SHA256 -Path $Path).Hash.ToLowerInvariant()
      if ($existingHash -ne $Sha256) { throw "Existing file hash mismatch: $Path" }
      return
    }
    $partialPath = "$Path.$([guid]::NewGuid().ToString('N')).part"
    try {
      Invoke-WebRequest -Uri $Uri -OutFile $partialPath -UseBasicParsing
      $downloadHash = (Get-FileHash -Algorithm SHA256 -Path $partialPath).Hash.ToLowerInvariant()
      if ($downloadHash -ne $Sha256) { throw "Downloaded file hash mismatch: $Uri" }
      Move-Item -LiteralPath $partialPath -Destination $Path
    }
    finally {
      if (Test-Path -LiteralPath $partialPath) {
        Remove-Item -LiteralPath $partialPath -Force
      }
    }
  }
  $packages = @(
    @{
      Name = 'QxlWddmDod_0.21.0.0_x64.msi'
      Uri = 'https://www.spice-space.org/download/windows/qxl-wddm-dod/qxl-wddm-dod-0.21/QxlWddmDod_0.21.0.0_x64.msi'
      Sha256 = 'cdc3031a30bbab2c22d0ee211a1ede49cd809ff3b208f7fdd07f5108b0b4c52b'
    },
    @{
      Name = 'spice-vdagent-x64-0.13.0.msi'
      Uri = 'https://github.com/nefarius/vd_agent/releases/download/v0.13.0/spice-vdagent-x64-0.13.0.msi'
      Sha256 = '01ece947b86b83c7f777ef9548b4bc61cfd783d0bd2ed99160cdee77686b62de'
    }
  )
  foreach ($package in $packages) {
    $package.Path = Join-Path $directory $package.Name
    Get-PinnedDownload -Uri $package.Uri -Path $package.Path -Sha256 $package.Sha256
    $actualHash = (Get-FileHash -Algorithm SHA256 -Path $package.Path).Hash.ToLowerInvariant()
    if ($actualHash -ne $package.Sha256) {
      throw "$($package.Name) SHA-256 mismatch: $actualHash; it was not installed."
    }
    $signature = Get-AuthenticodeSignature -FilePath $package.Path
    if ($signature.Status -ne 'Valid') {
      throw "$($package.Name) Authenticode status is $($signature.Status); it was not installed."
    }
    $signature.SignerCertificate | Format-List Subject, Issuer, NotAfter, Thumbprint
  }

  $isoLabel = 'virtio-win-0.1.302'
  $virtioVolume = Get-Volume -FileSystemLabel $isoLabel -ErrorAction SilentlyContinue |
    Select-Object -First 1
  $virtioIso = Join-Path $directory 'virtio-win-0.1.302.iso'
  $mountedByScript = $false
  try {
    if ($null -eq $virtioVolume) {
      $isoUri = 'https://fedorapeople.org/groups/virt/virtio-win/direct-downloads/archive-virtio/virtio-win-0.1.302-1/virtio-win-0.1.302.iso'
      $expectedIsoHash = '303f7ae40dad495d6ae474fdc571df58958a4dbc5c37a522d80f9a203867949d'
      Get-PinnedDownload -Uri $isoUri -Path $virtioIso -Sha256 $expectedIsoHash
      $diskImage = Mount-DiskImage -ImagePath $virtioIso -PassThru
      $mountedByScript = $true
      $virtioVolume = $diskImage | Get-Disk | Get-Partition | Get-Volume |
        Where-Object { $_.FileSystemLabel -eq $isoLabel } | Select-Object -First 1
    }
    if ($null -eq $virtioVolume -or -not $virtioVolume.DriveLetter) {
      throw "Could not find the mounted VirtIO-Win volume labeled $isoLabel."
    }
    $isoRoot = "$($virtioVolume.DriveLetter):\"
    $vioserInf = Join-Path $isoRoot 'vioserial\w11\amd64\vioser.inf'
    if (-not (Test-Path -LiteralPath $vioserInf)) {
      throw "Windows 11 x64 vioserial driver not found: $vioserInf"
    }
    pnputil.exe /add-driver $vioserInf /install
    if ($LASTEXITCODE -ne 0) { throw 'Windows rejected the signed vioserial driver.' }

    $rebootRequired = $false
    foreach ($package in $packages) {
      $arguments = "/i `"$($package.Path)`" /passive /norestart"
      $process = Start-Process -FilePath msiexec.exe -ArgumentList $arguments -Wait -PassThru
      if ($process.ExitCode -notin 0, 3010) {
        throw "$($package.Name) installer failed with exit code $($process.ExitCode)."
      }
      if ($process.ExitCode -eq 3010) { $rebootRequired = $true }
    }
  }
  finally {
    if ($mountedByScript) {
      Dismount-DiskImage -ImagePath $virtioIso
    }
  }

  'Display adapters:'
  Get-PnpDevice -Class Display | Format-Table Status, FriendlyName, InstanceId -AutoSize
  'SPICE-related services:'
  Get-Service | Where-Object { $_.Name -match 'spice|vdservice|vdagent' } |
    Format-Table Status, Name, DisplayName -AutoSize
  'Installed display driver packages:'
  pnputil.exe /enum-drivers /class Display
  if ($rebootRequired) { 'A normal Windows reboot is required to complete installation.' }
}
```

If recovery is needed, the guest-tools branch stages only vioserial, QXL DOD,
and SPICE vdagent; it does not install `viostor`, `vioscsi`, NetKVM, balloon,
or the all-in-one guest-tools bundle. Windows validates the vioserial catalog
during `pnputil`; stop if it rejects the signature. The rollback branch
restores only the backed-up `stornvme\StartOverride` DWORD. It does not revert
other Windows registry changes. The `.hiv` is the saved `stornvme` service-key
hive; if it does not contain the expected `Start` and `StartOverride` values,
stop rather than attempting a whole-SYSTEM-hive restore.

## Switching Between Native And VM Windows

The two boot paths use the same physical Windows installation; there is no
image synchronization or disk overlay:

- **Native → VM:** fully shut down Windows, boot Omarchy, confirm all Windows
  partitions are unmounted, and run `omarchy-windows-vm preflight`. Start only
  if it passes. The application-menu entry opens the console.
- **VM → native:** shut down from inside Windows, wait for
  `virsh -c qemu:///system domstate guinds` to say `shut off`, verify no QEMU
  process is using the SSD and no Windows partitions are mounted, then reboot
  to Windows Boot Manager. Never use managed-save, hibernate, or `virsh destroy`.

The launcher never auto-unmounts partitions or stops processes. Its preflight
checks disk serial, EFI PARTUUID, read-only state, mounts, active libvirt
domains, device users, and the persistent VM definition; it aborts on any
mismatch.

Guest VMX is intentionally disabled for this boot configuration. This prevents
Windows from using nested hardware virtualization and limits Hyper-V, WSL2,
Windows Sandbox, and potentially VBS. Do not re-enable it without separately
testing both native and VM boots.

## Future Kernel / QEMU Updates

After a host kernel, QEMU, libvirt, OVMF, or swtpm update, inspect the persistent
XML and run `omarchy-windows-vm preflight` while the VM is shut off. Verify raw
physical access, NVMe bus, VMX-off feature, Secure Boot, UUID/MAC/NVRAM/TPM,
localhost SPICE, QXL, NIC, and NAT network. Start only after those checks pass.
After a QEMU/libvirt change, perform and record both VM and native Windows boots
when practical. VM→native→VM round-trip validation is **not yet recorded as
complete**.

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
open it with `omarchy-windows-vm console` after the raw-disk preflight passes.
Do not force-stop a Windows guest merely because graceful shutdown takes time.

Native Windows boot remains the preferred path for gaming. Detecting the
Windows install on the second NVMe and adding it to the Omarchy boot menu is
covered in [`../omarchy-dualboot-windows.md`](../omarchy-dualboot-windows.md)
(`omarchy-windows-boot-detect`). GPU passthrough, Looking Glass, and VFIO GPU
configuration are not part of the default dotfiles workflow.
