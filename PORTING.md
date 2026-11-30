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

## Source audit at pinned U-Boot revision

The current EFI artifact is still the generic `efi-arm_app64_defconfig` application.
The pinned source revision is `imd-tec/qcom-u-boot@7b4825015a6cc3b1a22180039913b9d82696a2bb`.
The following gaps were confirmed by inspecting that exact revision:

- `arch/arm/mach-exynos/Kconfig` has Exynos7 targets for Espresso7420 and the
  A3/A5/A7 2017 phones, but no SM-A205W / Exynos7885 board target.
- The existing `configs/a5y17lte_defconfig` explicitly identifies the donor
  SM-A520F board as Exynos7880. It is a reference for code structure only and
  must not be treated as a validated SM-A205W configuration.
- `drivers/serial/serial_s5p.c` does not list
  `samsung,exynos7885-uart` or `samsung,exynos5433-uart` in its match table.
  Therefore the current DTB's UART2 node does not establish that this U-Boot
  revision can bind the native Samsung UART driver. The EFI application still
  uses the EDK2 console protocol; it does not use this native UART driver.
- The Exynos7885 SoC description identifies eMMC at `0x13500000` with
  `samsung,exynos7885-dw-mshc-smu` and separate BIU/CIU clocks. The pinned
  U-Boot `exynos_dw_mmc` driver does not match the Exynos7885 compatible
  directly, but it does match the fallback `samsung,exynos7-dw-mshc-smu`
  compatible. Its Exynos7 variant also applies `DWMCI_QUIRK_DISABLE_SMU`
  register writes. This is not enough evidence to enable the node: A205W
  clocking, pinmux, SMU semantics and timing values remain unvalidated. The
  diagnostic DTB therefore keeps eMMC disabled.

## Bring-up gates

1. Keep the generic EFI application as the known-buildable handoff artifact.
2. Add and compile a native Exynos7885/A205W board target only after the
   required SoC, clock, pinctrl, UART and SMU/eMMC driver bindings are present.
3. Validate UART and eMMC in read-only mode before adding any boot or storage
   write path. Use a device-verified A205W DTB for memory and reserved-memory
   layout; do not infer those values from the minimal diagnostic DTB.

A successful EFI build proves PE/COFF packaging and compilation only. It does
not prove native Exynos initialization, UART output, eMMC enumeration or Linux
handoff on physical hardware.

## CI source compatibility guard

The GitHub Actions workflow now checks the pinned source before building:

- It confirms that the serial driver still lacks Exynos5433/7885 UART matches;
  native UART support is not claimed by this EFI artifact.
- It confirms that the Exynos DW-MMC driver has an Exynos7 fallback match and
  uses the SMU-disable quirk, while lacking a direct Exynos7885 match.
- It confirms that no `TARGET_SM_A205W` native board target has appeared in
  the pinned source unnoticed.

These checks prevent a source revision change from silently invalidating the
porting assessment. They do not probe the phone's hardware.
