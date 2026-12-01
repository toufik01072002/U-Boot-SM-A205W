# Alpine Linux boot profiles — SM-A205W

This directory contains two independent, non-destructive U-Boot profiles for
the Galaxy A20 (SM-A205W / Exynos7885).

## 1. Upstream kernel

Script: `boot.cmd`

Expected files:

```
/media/0/UEFI/Alpine/virtual-boot/
  Image
  initramfs-alpine
  exynos7885-a205w-virtual.dtb
```

## 2. Downstream Eureka kernel

Script: `boot-downstream.cmd`

Expected files on userdata:

```
/media/0/UEFI/ALP/downstream/
  Image
  initramfs-alpine
  dtbs/exynos7885.dtb
```

This matches the downstream #35 layout staged on the phone. The script uses
`console=ttySAC2,115200` and deliberately omits `earlycon` until the UART
mapping is confirmed for this downstream kernel and DTB.

## Automatic launch from U-Boot

The current CI build embeds an experimental automatic boot profile:
- `bootdelay=0`
- `bootcmd=run alpine_boot`
- `alpine_boot` loads the downstream kernel, initramfs and DTB, then calls
  `booti` without requiring a command at the U-Boot prompt.
- The current profile targets `mmc 0:33` and the userdata path
  `media/0/UEFI/ALP/downstream`.

This device/partition mapping is an initial launch attempt, not yet confirmed
on the generic EFI application. If U-Boot cannot access that block device or
EXT4 filesystem, the script prints an error and returns to the U-Boot prompt.
The user can interrupt the zero-delay autoboot with a keypress. The build
keeps `stdout=vidconsole` and does not enable `stdin` or `stderr`.

## Shared rootfs handoff

The initramfs must mount userdata and locate
`/media/0/UEFI/ALP/rootfs`, mount/bind required virtual filesystems, and
switch root to `/sbin/init`. The boot profile passes `rdinit=/init` and
does not set `root=/dev/mmcblk0p33`, because Alpine is a directory inside
userdata rather than the userdata partition itself.

The boot script only loads the kernel, initramfs and DTB into RAM and calls
`booti`; it does not write any Android partition.

## Current limitations and safety

- A successful U-Boot EFI build does not prove Linux handoff or storage access.
- The published U-Boot remains a generic ARM64 EFI application. Native
  Exynos7885 eMMC/MMC, clocks, pinctrl and UART support is incomplete.
- The downstream DTB must match the exact Eureka kernel and its RAM/reserved
  memory layout must be validated on the handset before production boot.
- Do not enable unattended autoboot until U-Boot's actual read-only storage
  device and filesystem access have been confirmed.
- No Android boot, recovery or vbmeta partition is modified by this profile.
