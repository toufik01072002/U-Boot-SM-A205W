# Alpine Linux boot profile for Samsung SM-A205W (Exynos7885)
# Files are loaded from the verified userdata directory. Read-only only.

setenv bootdev mmc
setenv bootpart 0:33
setenv bootdir /media/0/UEFI/Alpine/virtual-boot

# Non-overlapping handoff addresses in the currently validated RAM layout.
setenv kernel_addr_r 0xB5880000
setenv ramdisk_addr_r 0xB521C000
setenv fdt_addr_r 0xB6A1C000

setenv console_args 'console=ttySAC2,115200 earlycon=exynos4210_serial,0x13820000'
# The initramfs mounts userdata and switches to /media/0/UEFI/ALP/rootfs.
# Do not pass userdata itself as Linux root: Alpine rootfs is a directory.
setenv alpine_args 'rdinit=/init'

echo "SM-A205W: loading Alpine upstream payload..."

if ext4load ${bootdev} ${bootpart} ${kernel_addr_r} ${bootdir}/Image; then
    setenv kernel_size ${filesize}
    echo "Kernel loaded: ${kernel_size} bytes at ${kernel_addr_r}"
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

if ext4load ${bootdev} ${bootpart} ${fdt_addr_r} ${bootdir}/exynos7885-a205w-virtual.dtb; then
    setenv fdt_size ${filesize}
    echo "DTB loaded: ${fdt_size} bytes at ${fdt_addr_r}"
else
    echo "ERROR: cannot load ${bootdir}/exynos7885-a205w-virtual.dtb"
    exit
fi

setenv bootargs "${console_args} ${alpine_args}"
echo "Handoff: booti ${kernel_addr_r} ${ramdisk_addr_r}:${ramdisk_size} ${fdt_addr_r}"
booti ${kernel_addr_r} ${ramdisk_addr_r}:${ramdisk_size} ${fdt_addr_r}
