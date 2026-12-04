{
  description = "simos kernel dev shell";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs =
    { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      limineAll = pkgs.limine.override { enableAll = true; };
    in
    {
      devShells.${system}.default = pkgs.mkShell {
        packages = with pkgs; [
          zig_0_16
          xorriso
          mtools
          qemu
          gdb
          limine
          pkgsCross.aarch64-multiplatform.OVMF
        ];

        # Path to UEFI firmware for QEMU (optional):
        # qemu-system-x86_64 -bios $OVMF/FV/OVMF.fd -cdrom simos.iso
        OVMF = "${pkgs.OVMF.fd}";
        AAVMF = "${pkgs.pkgsCross.aarch64-multiplatform.OVMF.fd}/FV/AAVMF_CODE.fd";
        RISCV_FW = "${pkgs.pkgsCross.riscv64.OVMF.fd}/FV/RISCV_VIRT_CODE.fd";
        RISCV_VARS = "${pkgs.pkgsCross.riscv64.OVMF.fd}/FV/RISCV_VIRT_VARS.fd";
        LOONGARCH_FW = "${pkgs.pkgsCross.loongarch64-linux.OVMF.fd}/FV/LOONGARCH_VIRT_CODE.fd";
        LOONGARCH_VARS = "${pkgs.pkgsCross.loongarch64-linux.OVMF.fd}/FV/LOONGARCH_VIRT_VARS.fd";
        LIMINE_DIR = "${limineAll}/share/limine";
      };
    };
}
