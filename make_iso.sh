#!/bin/sh
set -e

mkdir -p bin/iso_root/boot/limine bin/iso_root/EFI/BOOT
cp bin/simos bin/iso_root/boot/
cp limine.conf bin/iso_root/boot/limine/
cp --no-preserve=mode "$LIMINE_DIR"/limine-bios.sys \
    "$LIMINE_DIR"/limine-bios-cd.bin bin/iso_root/boot/limine/
cp --no-preserve=mode "$LIMINE_DIR"/BOOTX64.EFI bin/iso_root/EFI/BOOT/

rm -f bin/iso_root/boot/efiboot.img
dd if=/dev/zero of=bin/iso_root/boot/efiboot.img bs=1M count=4
mformat -i bin/iso_root/boot/efiboot.img ::
mmd -i bin/iso_root/boot/efiboot.img ::/EFI ::/EFI/BOOT
mcopy -i bin/iso_root/boot/efiboot.img "$LIMINE_DIR"/BOOTX64.EFI ::/EFI/BOOT/

xorriso -as mkisofs -R -r -J \
    -b boot/limine/limine-bios-cd.bin \
    -no-emul-boot -boot-load-size 4 -boot-info-table \
    --efi-boot boot/efiboot.img \
    -efi-boot-part --efi-boot-image --protective-msdos-label \
    bin/iso_root -o bin/simos.iso

limine bios-install --force bin/simos.iso

