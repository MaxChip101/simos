#!/bin/sh
set -e

: "${ARCH:?ARCH not set}"
: "${LIMINE_DIR:?LIMINE_DIR not set}"

case "$ARCH" in
  x86_64)      EFI=BOOTX64.EFI ;;
  aarch64)     EFI=BOOTAA64.EFI ;;
  riscv64)     EFI=BOOTRISCV64.EFI ;;
  loongarch64) EFI=BOOTLOONGARCH64.EFI ;;
  *) echo "unsupported ARCH: $ARCH" >&2; exit 1 ;;
esac

ROOT=bin/iso_root
rm -rf "$ROOT"
mkdir -p "$ROOT/boot/limine" "$ROOT/EFI/BOOT"

cp "bin/simos-$ARCH" "$ROOT/boot/simos"
cp limine.conf "$ROOT/boot/limine/"
cp --no-preserve=mode "$LIMINE_DIR/$EFI" "$ROOT/EFI/BOOT/"

rm -f "$ROOT/boot/efiboot.img"
dd if=/dev/zero of="$ROOT/boot/efiboot.img" bs=1M count=4
mformat -i "$ROOT/boot/efiboot.img" ::
mmd -i "$ROOT/boot/efiboot.img" ::/EFI ::/EFI/BOOT
mcopy -i "$ROOT/boot/efiboot.img" "$LIMINE_DIR/$EFI" ::/EFI/BOOT/

if [ "$ARCH" = x86_64 ]; then
  cp --no-preserve=mode "$LIMINE_DIR"/limine-bios.sys \
     "$LIMINE_DIR"/limine-bios-cd.bin "$ROOT/boot/limine/"
  xorriso -as mkisofs -R -r -J \
    -b boot/limine/limine-bios-cd.bin \
    -no-emul-boot -boot-load-size 4 -boot-info-table \
    --efi-boot boot/efiboot.img \
    -efi-boot-part --efi-boot-image --protective-msdos-label \
    "$ROOT" -o bin/simos.iso
  limine bios-install --force bin/simos.iso
else
  xorriso -as mkisofs -R -r -J \
    --efi-boot boot/efiboot.img \
    -efi-boot-part --efi-boot-image --protective-msdos-label \
    "$ROOT" -o bin/simos.iso
fi
