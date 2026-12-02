#!/bin/sh
set -e

qemu-system-x86_64 -bios "$OVMF/FV/OVMF.fd" \
  -drive file=bin/simos.iso,format=raw,if=none,id=usb \
  -device qemu-xhci -device usb-storage,drive=usb \
  -m 256M -serial stdio
