# Alpine Linux boot profile — SM-A205W

This directory contains the first U-Boot boot-script profile for the Galaxy A20
(SM-A205W / Exynos7885). It is a non-destructive starting configuration.

## Expected files

The script expects these files on an EXT4 partition readable by U-Boot:

```
/media/0/UEFI/Alpine/virtual-boot/
  Image
  initramfs-alpine
  exynos7885-a205w-virtual.dtb
```

The profile currently selects `mmc 0:33` (the userdata partition) and uses
`ext4load`. If U-Boot enumerates the eMMC differently, change `bootdev`,
`bootpart`, and `bootdir` at the top of `boot.cmd`.

## Launch

At the U-Boot prompt, after the storage and EXT4 commands are available:

```
load mmc 0:33 ${scriptaddr} /media/0/UEFI/Alpine/boot.scr
source ${scriptaddr}
```

To create `boot.scr` from `boot.cmd`, use U-Boot's `mkimage` tool on a
Linux build host:

```
mkimage -A arm64 -T script -C none -n "SM-A205W Alpine boot" \
  -d boot.cmd boot.scr
```

Alternatively, transfer `boot.cmd` and enter its commands manually.

## Kernel handoff

The script loads the ARM64 `Image`, gzip initramfs, and Exynos7885 DTB at the
RAM addresses already used by the current EDK2 handoff work, then calls
`booti`. It preserves the initramfs byte count before loading the DTB.

The kernel command line selects UART2 at `0x13820000` and starts `/init`
inside the initramfs. The initramfs must mount userdata partition
`/dev/mmcblk0p33`, locate the Alpine rootfs directory under
`/media/0/UEFI/ALP/rootfs`, mount/bind the required virtual filesystems, and
switch_root to `/sbin/init`.

## Current limitations

- This is a boot profile, not proof of a working Alpine boot.
- The current U-Boot EFI build is a generic ARM64 EFI application. The
  Exynos7885 eMMC/MMC, clock, pinctrl, and UART native support is not yet
  complete. Therefore `mmc` and `ext4load` may not be available in the
  running U-Boot yet.
- Android userdata encryption can prevent U-Boot/Linux from reading the
  partition directly. The script assumes the selected partition is readable.
- The DTB is the current virtual-boot DTB, not a validated native U-Boot DTB.
- No Android partition is written or modified by this profile.

The generic EFI binary remains the recovery/fallback path.
