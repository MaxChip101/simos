const std = @import("std");

fn targetQuery(arch: std.Target.Cpu.Arch) std.Target.Query {
    var q: std.Target.Query = .{
        .cpu_arch = arch,
        .os_tag = .freestanding,
        .abi = .none,
    };

    switch (arch) {
        .x86_64 => {
            const f = std.Target.x86;
            q.cpu_features_add = f.featureSet(&.{.soft_float});
            q.cpu_features_sub = f.featureSet(&.{ .mmx, .sse, .sse2, .avx, .avx2 });
        },
        .aarch64 => {
            const f = std.Target.aarch64;
            q.cpu_features_sub = f.featureSet(&.{ .fp_armv8, .neon });
        },
        .riscv64 => {
            const f = std.Target.riscv;
            q.cpu_features_sub = f.featureSet(&.{ .d, .f, .v });
        },
        .loongarch64 => {
            const f = std.Target.loongarch;
            q.cpu_features_sub = f.featureSet(&.{ .d, .f, .lsx, .lasx });
        },
        else => @panic("unsupported architecture"),
    }
    return q;
}

pub fn build(b: *std.Build) void {
    const arch = b.option(
        std.Target.Cpu.Arch,
        "arch",
        "Target architecture: x86_64, aarch64, riscv64, loongarch64 (default x86_64)",
    ) orelse .x86_64;

    const target = b.resolveTargetQuery(targetQuery(arch));
    const optimize = b.standardOptimizeOption(.{});
    const arch_name = @tagName(arch);

    const exe = b.addExecutable(.{
        .name = b.fmt("simos-{s}", .{arch_name}),
        .use_lld = true,
        .use_llvm = true,
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .optimize = optimize,
            .target = target,
            .code_model = switch (arch) {
                .x86_64 => .kernel,
                .riscv64 => .medium,
                else => .default,
            },
            .red_zone = if (arch == .x86_64) false else null,
            .sanitize_c = .off,
        }),
    });

    exe.setLinkerScript(b.path("linker.ld"));

    const install_exe = b.addInstallArtifact(exe, .{
        .dest_dir = .{ .override = .{ .custom = "../bin" } },
    });
    b.getInstallStep().dependOn(&install_exe.step);

    const build_iso = b.addSystemCommand(&.{ "sh", "-c", "./make_iso.sh" });
    build_iso.setEnvironmentVariable("ARCH", arch_name);
    build_iso.step.dependOn(&install_exe.step);

    const iso_step = b.step("iso", "Build an iso from the zig binary");
    iso_step.dependOn(&build_iso.step);

    const run_cmd = b.addSystemCommand(&.{ "sh", "-c", "./run.sh" });
    run_cmd.setEnvironmentVariable("ARCH", arch_name);
    run_cmd.step.dependOn(iso_step);

    const run_step = b.step("run", "Build and run the ISO");
    run_step.dependOn(&run_cmd.step);
}
