#!/bin/sh
set -e
: "${ARCH:?ARCH not set}"

case "$ARCH" in
  x86_64)
    exec qemu-system-x86_64 -bios "$OVMF/FV/OVMF.fd" \
      -drive file=bin/simos.iso,format=raw,if=none,id=usb \
      -device qemu-xhci -device usb-storage,drive=usb \
      -m 256M -serial stdio ;;
  aarch64)
    exec qemu-system-aarch64 -M virt -cpu cortex-a72 -m 256M \
      -drive if=pflash,format=raw,readonly=on,file="$AAVMF" \
      -device ramfb -device qemu-xhci -device usb-kbd \
      -drive file=bin/simos.iso,format=raw,if=none,id=cd \
      -device usb-storage,drive=cd -serial stdio ;;
  riscv64)
  cp -n "$RISCV_VARS" bin/riscv_vars.fd && chmod +w bin/riscv_vars.fd
  exec qemu-system-riscv64 -M virt -cpu max -m 256M \
    -drive if=pflash,format=raw,unit=0,readonly=on,file="$RISCV_FW" \
    -drive if=pflash,format=raw,unit=1,file=bin/riscv_vars.fd \
    -device ramfb -device qemu-xhci -device usb-kbd \
    -drive file=bin/simos.iso,format=raw,if=none,id=cd \
    -device usb-storage,drive=cd -serial stdio ;;
  loongarch64)
  exec qemu-system-loongarch64 -M virt -cpu la464 -m 512M \
    -bios "$LOONGARCH_FW" \
    -device VGA \
    -device qemu-xhci -device usb-kbd \
    -device virtio-scsi-pci,id=scsi0 \
    -drive file=bin/simos.iso,format=raw,if=none,id=cd,media=cdrom,readonly=on \
    -device scsi-cd,drive=cd,bus=scsi0.0 \
    -serial stdio ;;
esac
