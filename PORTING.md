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

## Linux upstream handoff through U-Boot EFI

The selected boot chain is now:

`BootShim -> EDK2 -> u-boot-sm-a205w.efi -> upstream ARM64 Linux Image -> Alpine`

EDK2 remains the first-stage firmware and starts U-Boot as an EFI application.
U-Boot, not EDK2's Multiboot code, owns the Linux handoff. The EFI build
explicitly enables `booti`, FDT commands, read-only EXT4/FAT readers and
partition inspection. EXT4/FAT write commands remain disabled.

Expected Linux payload (to be staged on a filesystem exposed to U-Boot):

- upstream ARM64 `Image`
- validated SM-A205W Exynos7885 DTB (the current diagnostic DTB is not yet
  approved as the production DTB)
- Alpine initramfs containing the rootfs mount and switch_root logic

The first hardware test is deliberately limited to U-Boot EFI startup,
console availability, and discovery/read-only listing of the EDK2-visible
filesystem. Do not hardcode an MMC device number or assume that the EDK2
`FS4:` mapping is preserved as a U-Boot `mmc` device: confirm U-Boot's
actual EFI Block I/O / filesystem view first. Only then add a board-specific
read-only boot script with the verified device and paths.

The eventual ARM64 handoff uses U-Boot's `booti` command with the Linux
`Image`, initramfs and FDT. Kernel command line and initramfs rootfs path
must be verified against the existing Alpine layout before attempting the
first Linux boot. No Android partition writes or flashing are part of this
workflow.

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


## Follow-up audit: native pinctrl, clock and UART binding

The pinned U-Boot source contains a reusable Exynos78x0 pinctrl implementation,
 but it is not directly compatible with the Exynos7885 DTB as currently
 described:

- `drivers/pinctrl/exynos/pinctrl-exynos78x0.c` matches only
  `samsung,exynos78x0-pinctrl`. The upstream Exynos7885 nodes use
  `samsung,exynos7885-pinctrl` at ALIVE (0x11cb0000), FSYS (0x13430000),
  TOP (0x139b0000) and DISPAUD (0x148f0000). Do not add a compatible alias
  until the bank tables and interrupt/wakeup layouts have been compared with
  the Exynos7885 definitions; the existing 78x0 tables are not proof of an
  exact 7885 match.
- The pinned `drivers/clk/exynos/Makefile` builds Exynos7420 and Exynos850
  clock drivers only. It has no Exynos7885 CMU driver. The Linux Exynos7885
  description identifies CMU_PERI at 0x10010000, CMU_CORE at 0x12000000,
  CMU_TOP at 0x12060000 and CMU_FSYS at 0x13400000. These are reference
  addresses, not permission to program the registers from U-Boot.
- The Exynos7885 UART nodes use `samsung,exynos5433-uart` (UART2 at
  0x13820000). The pinned U-Boot `serial_s5p` match table has neither this
  compatible nor `samsung,exynos7885-uart`; it currently matches Exynos4210
  and Exynos850 UARTs only. Native UART must remain disabled until the
  register layout, clock source/rate and pin routing are verified.

### Next implementation gate

1. Import or adapt the Exynos78x0 pinctrl driver only as a source reference.
2. Build an Exynos7885-specific pin-bank table from the current Linux
   Exynos7885 pinctrl definitions and the A205W known-good DTB; keep pinctrl
   disabled until the table comparison is complete.
3. Add a separate Exynos7885 CMU implementation only after mapping the
   required UART clock path and safe read-only register observations.
4. Add the Exynos5433 UART compatible only after confirming the S5P register
   layout and baud clock; retain the EDK2 console as the fallback.
5. Keep eMMC disabled and all storage operations read-only throughout this
   stage. The generic EFI application remains the recovery baseline.

The Exynos7885 addresses and compatibles above are cross-checked against the
upstream Linux `exynos7885.dtsi`; they do not establish A205W pin routing or
hardware-level operation.
