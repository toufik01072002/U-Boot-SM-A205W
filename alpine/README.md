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

This uses the current virtual-boot DTB and UART2 early console setting.

## 2. Downstream Eureka kernel

Script: `boot-downstream.cmd`

Expected files:

```
/media/0/UEFI/Alpine/downstream/
  Image
  initramfs-alpine
  A20.dtb
```

Place the SM-A205W downstream/Eureka kernel image at `Image`, the Alpine
initramfs at `initramfs-alpine`, and the native downstream device tree
(`A20.dtb`, the 156 KB Eureka Exynos7885 DTB) in this directory.

The downstream profile deliberately omits `earlycon` until its UART address
and compatible are confirmed for this exact downstream kernel/DTB. It uses
`console=ttySAC2,115200` as the initial console setting.

## Launch

At the U-Boot prompt, once MMC and EXT4 commands are available, load and run
the selected script. For the upstream profile:

```
load mmc 0:33 ${scriptaddr} /media/0/UEFI/Alpine/boot.scr
source ${scriptaddr}
```

For the downstream profile:

```
load mmc 0:33 ${scriptaddr} /media/0/UEFI/Alpine/boot-downstream.scr
source ${scriptaddr}
```

Create the matching script image on a Linux build host with `mkimage`:

```
mkimage -A arm64 -T script -C none -n "SM-A205W Alpine downstream" \
  -d boot-downstream.cmd boot-downstream.scr
```

The source `.cmd` file can also be entered manually at the U-Boot prompt.

## Shared rootfs handoff

Both profiles load an ARM64 kernel, the Alpine initramfs, and a DTB, then call
`booti`. The initramfs is responsible for mounting userdata
`/dev/mmcblk0p33` read-only/read-write as required by its own mount logic,
locating `/media/0/UEFI/ALP/rootfs`, mounting/binding required virtual
filesystems, and switching root to `/sbin/init`. The boot profile passes
`rdinit=/init` and deliberately does not set `root=/dev/mmcblk0p33`: the
Alpine root filesystem is a directory inside userdata, not the userdata
partition itself.

The scripts use the current handoff RAM addresses and do not write to any
partition. Only run one profile at a time.

## Current limitations

- These are boot configurations, not proof that either kernel boots Alpine.
- The U-Boot EFI build is still a generic ARM64 EFI application. Native
  Exynos7885 eMMC/MMC, clocks, pinctrl, and UART support is not complete;
  therefore `mmc` and `ext4load` may not yet be available at runtime.
- Android userdata encryption may prevent direct access to the userdata
  partition.
- The downstream `A20.dtb` must match the exact downstream kernel build.
  The UART selection and RAM layout still require on-device validation.
- The generic EFI binary remains the fallback. No Android partition is
  written or modified by either profile.
