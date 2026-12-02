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
        ];

        # Path to UEFI firmware for QEMU (optional):
        # qemu-system-x86_64 -bios $OVMF/FV/OVMF.fd -cdrom simos.iso
        OVMF = "${pkgs.OVMF.fd}";
        LIMINE_DIR = "${limineAll}/share/limine";
      };
    };
}
