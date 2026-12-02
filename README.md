# U-Boot EFI application for Samsung SM-A205W

This repository builds U-Boot as an **AArch64 UEFI application** intended to be launched by the existing EDK2 firmware on the Samsung Galaxy A20 (SM-A205W, Exynos 7885).

## Boot chain

`BootShim → EDK2 → u-boot-app.efi → Linux`

This project does not replace BootShim or EDK2 and does not write Android boot, recovery, or vbmeta partitions. The GitHub Actions workflow only builds and publishes the EFI application as an artifact.

## Build source

The workflow uses the ARM64 EFI-application implementation from the IMD-Tec U-Boot tree, pinned to commit:

`imd-tec/qcom-u-boot@7b4825015a6cc3b1a22180039913b9d82696a2bb`

That source contains `configs/efi-arm_app64_defconfig` and the ARM64 EFI client startup/relocation support required to produce `u-boot-app.efi`.

## Build

Run **Actions → Build U-Boot ARM64 EFI app → Run workflow**. The resulting artifact is named `u-boot-sm-a205w-efi`.

## Current scope

- Cross-compile the generic ARM64 EFI application.
- Verify that the output is a 64-bit AArch64 PE/COFF EFI application.
- Publish the binary and build metadata.

This is not yet a complete Exynos 7885 U-Boot board port. Device-specific UART, storage, GPIO, clock, pinctrl and display support, plus a validated Linux boot configuration, must be added and tested separately before expecting full hardware functionality.

## Downstream handoff diagnostic

The EFI build prints `BOOTARGS` immediately before `booti`. If `booti` returns, it prints `ERROR: BOOTI_RETURNED`; a normal Linux handoff should not reach that marker.
