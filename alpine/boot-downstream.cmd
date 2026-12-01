# Alpine Linux boot profile for the SM-A205W downstream/Eureka kernel
# Files are loaded from the verified userdata directory. Read-only only.

setenv bootdev mmc
setenv bootpart 0:33
setenv bootdir /media/0/UEFI/Alpine/downstream

# Keep the same non-overlapping handoff layout as the upstream profile.
setenv kernel_addr_r 0xB5880000
setenv ramdisk_addr_r 0xB521C000
setenv fdt_addr_r 0xB6A1C000

# No earlycon until the downstream UART mapping is confirmed.
setenv console_args 'console=ttySAC2,115200'
# Initramfs mounts userdata and switches to the Alpine rootfs directory.
setenv alpine_args 'rdinit=/init'

echo "SM-A205W: loading Alpine downstream payload..."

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

if ext4load ${bootdev} ${bootpart} ${fdt_addr_r} ${bootdir}/A20.dtb; then
    setenv fdt_size ${filesize}
    echo "Eureka DTB loaded: ${fdt_size} bytes at ${fdt_addr_r}"
else
    echo "ERROR: cannot load ${bootdir}/A20.dtb"
    exit
fi

setenv bootargs "${console_args} ${alpine_args}"
echo "Handoff: booti ${kernel_addr_r} ${ramdisk_addr_r}:${ramdisk_size} ${fdt_addr_r}"
booti ${kernel_addr_r} ${ramdisk_addr_r}:${ramdisk_size} ${fdt_addr_r}
