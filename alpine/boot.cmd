# Alpine Linux boot profile for Samsung SM-A205W (Exynos7885)
#
# Files expected on an EXT4-readable partition:
#   /UEFI/Alpine/virtual-boot/Image
#   /UEFI/Alpine/virtual-boot/initramfs-alpine
#   /UEFI/Alpine/virtual-boot/exynos7885-a205w-virtual.dtb
#
# Adjust bootdev/bootpart if the storage enumeration differs.
# This profile does not write to any partition.

setenv bootdev mmc
setenv bootpart 0:33
setenv bootdir /media/0/UEFI/Alpine/virtual-boot

setenv kernel_addr_r 0xB5880000
setenv ramdisk_addr_r 0xB521C000
setenv fdt_addr_r 0xB6A1C000

setenv console_args 'console=ttySAC2,115200 earlycon=exynos4210_serial,0x13820000'
setenv alpine_args 'rdinit=/init root=/dev/mmcblk0p33 rootfstype=ext4 rootwait rw'

echo "SM-A205W: loading Alpine Linux files..."

if ext4load ${bootdev} ${bootpart} ${kernel_addr_r} ${bootdir}/Image; then
    echo "Kernel loaded"
else
    echo "ERROR: cannot read Image from ${bootdev} ${bootpart}"
    exit
fi

if ext4load ${bootdev} ${bootpart} ${ramdisk_addr_r} ${bootdir}/initramfs-alpine; then
    setenv ramdisk_size ${filesize}
    echo "Alpine initramfs loaded (${ramdisk_size} bytes)"
else
    echo "ERROR: cannot read initramfs-alpine"
    exit
fi

if ext4load ${bootdev} ${bootpart} ${fdt_addr_r} ${bootdir}/exynos7885-a205w-virtual.dtb; then
    echo "Exynos7885 DTB loaded"
else
    echo "ERROR: cannot read Exynos7885 DTB"
    exit
fi

setenv bootargs "${console_args} ${alpine_args}"
echo "Starting Alpine kernel..."
booti ${kernel_addr_r} ${ramdisk_addr_r}:${ramdisk_size} ${fdt_addr_r}
