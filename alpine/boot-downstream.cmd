# Alpine Linux boot profile for the SM-A205W downstream kernel
#
# Expected files:
#   /UEFI/Alpine/downstream/Image
#   /UEFI/Alpine/downstream/initramfs-alpine
#   /UEFI/Alpine/downstream/A20.dtb
#
# A20.dtb is the native Eureka/Exynos7885 downstream DTB, not the
# small virtual-boot DTB used by the upstream profile.
# Read-only boot preparation: this script does not write partitions.

setenv bootdev mmc
setenv bootpart 0:33
setenv bootdir /media/0/UEFI/Alpine/downstream

setenv kernel_addr_r 0xB5880000
setenv ramdisk_addr_r 0xB521C000
setenv fdt_addr_r 0xB6A1C000

# Keep earlycon disabled until the downstream DTB/UART mapping is confirmed.
setenv console_args 'console=ttySAC2,115200'
setenv alpine_args 'rdinit=/init root=/dev/mmcblk0p33 rootfstype=ext4 rootwait rw'

echo "SM-A205W: loading Alpine with downstream kernel..."

if ext4load ${bootdev} ${bootpart} ${kernel_addr_r} ${bootdir}/Image; then
    echo "Downstream kernel loaded"
else
    echo "ERROR: cannot read downstream Image"
    exit
fi

if ext4load ${bootdev} ${bootpart} ${ramdisk_addr_r} ${bootdir}/initramfs-alpine; then
    setenv ramdisk_size ${filesize}
    echo "Alpine initramfs loaded (${ramdisk_size} bytes)"
else
    echo "ERROR: cannot read initramfs-alpine"
    exit
fi

if ext4load ${bootdev} ${bootpart} ${fdt_addr_r} ${bootdir}/A20.dtb; then
    echo "Downstream Eureka A20 DTB loaded"
else
    echo "ERROR: cannot read A20.dtb"
    exit
fi

setenv bootargs "${console_args} ${alpine_args}"
echo "Starting downstream kernel..."
booti ${kernel_addr_r} ${ramdisk_addr_r}:${ramdisk_size} ${fdt_addr_r}
