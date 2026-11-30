# SM-A205W / Exynos 7885 bring-up

## Current baseline

The published `u-boot-sm-a205w.efi` is a generic AArch64 UEFI application.
It is not yet a native Exynos 7885 board build and does not initialize the
SoC's clocks, pinctrl, UART or MMC controller itself.

The first bring-up stage deliberately uses EDK2's UEFI services and adds a
separate, conservative board DTB for inspection and later Linux handoff.

## Hardware references

- Board: Samsung Galaxy A20, SM-A205W (`samsung,a205w`)
- SoC: Samsung Exynos 7885 (`samsung,exynos7885`)
- UART2 register base in upstream Exynos7885 DTSI: `0x13820000`
- GIC distributor/interface bases in upstream DTSI: `0x12301000` / `0x12302000`
- eMMC controller in upstream DTSI: `0x13500000`

The UART2 base is a register-map reference, not proof that the physical UART
pins are routed or that clocks/pinctrl are configured on this handset.

## DTB policy

`board/samsung/sm-a205w/exynos7885-sm-a205w.dts` is an initial diagnostic
board description. It inherits the upstream Exynos7885 SoC description,
selects UART2 as stdout and sets the 26 MHz oscillator reference.

MMC is intentionally left disabled. Do not enable eMMC or high-speed modes
until the A205W-specific pinmux, clock tree, SMU behavior and timing values
have been confirmed. Do not use this DTB as a production Linux DTB yet:
RAM banks, reserved memory, display, regulators and the full board wiring
still require validation against the device's known-good DTB.

## Safety

- No Android boot, recovery or vbmeta partition is modified.
- The build produces EFI and DTB files as GitHub Actions artifacts only.
- The EFI app continues to rely on EDK2 UEFI protocols at this stage.

## Read-only first-stage policy

The ARM64 EFI application is built with U-Boot filesystem write commands
`CONFIG_CMD_EXT4_WRITE` and `CONFIG_FAT_WRITE` disabled. This keeps the
initial EDK2 handoff and storage-enumeration stage read-only at the U-Boot
command level. Do not add partition-writing, formatting or environment-save
commands to this diagnostic build. Android partitions remain untouched.