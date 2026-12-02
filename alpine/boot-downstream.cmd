# Alpine Linux boot profile for the SM-A205W downstream/Eureka kernel
# Payload layout on userdata:
# /media/0/UEFI/ALP/downstream/{Image,initramfs-alpine,dtbs/exynos7885.dtb}
# Read-only loading only. No Android partition writes.

setenv bootdev efi
setenv bootpart 0:21
setenv bootdir /media/0/UEFI/ALP/downstream

# Keep the previously selected non-overlapping handoff addresses.
setenv kernel_addr_r 0x98000000
setenv ramdisk_addr_r 0x9A000000
setenv fdt_addr_r 0x9E000000

# Early console on Exynos UART2; verbose kernel log for first real handoff.
setenv console_args 'console=tty0 console=ttySAC2,115200 earlycon=exynos4210_serial,0x13820000 ignore_loglevel loglevel=8'
setenv alpine_args 'rdinit=/init'

echo "SM-A205W: loading Alpine downstream..."

if ext4load ${bootdev} ${bootpart} ${kernel_addr_r} ${bootdir}/Image; then
    setenv kernel_size ${filesize}
    echo "Downstream kernel loaded: ${kernel_size} bytes at ${kernel_addr_r}"
else
    echo "ERROR: cannot load ${bootdir}/Image"
    exit
fi

if ext4load ${bootdev} ${bootpart} ${ramdisk_addr_r} ${bootdir}/initramfs-alpine; then
    setenv ramdisk_size ${filesize}
    echo "Initramfs loaded: ${ramdisk_size} bytes at ${ramdisk_addr_r}"
else
    echo "ERROR: cannot load ${bootdir}/initramfs-alpine"
    exit
fi

if ext4load ${bootdev} ${bootpart} ${fdt_addr_r} ${bootdir}/dtbs/exynos7885.dtb; then
    setenv fdt_size ${filesize}
    echo "Eureka Exynos7885 DTB loaded: ${fdt_size} bytes at ${fdt_addr_r}"
else
    echo "ERROR: cannot load ${bootdir}/dtbs/exynos7885.dtb"
    exit
fi

setenv bootargs "${console_args} ${alpine_args}"
echo "Handoff: booti ${kernel_addr_r} ${ramdisk_addr_r}:${ramdisk_size} ${fdt_addr_r}"
booti ${kernel_addr_r} ${ramdisk_addr_r}:${ramdisk_size} ${fdt_addr_r}
