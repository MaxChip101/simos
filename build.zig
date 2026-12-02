const std = @import("std");

pub fn build(b: *std.Build) void {
    const x86 = std.Target.x86;

    const target = b.standardTargetOptions(.{
        .default_target = .{
            .cpu_arch = .x86_64,
            .os_tag = .freestanding,
            .abi = .none,
            .cpu_features_add = x86.featureSet(&.{.soft_float}),
            .cpu_features_sub = x86.featureSet(&.{ .mmx, .sse, .sse2, .avx, .avx2 }),
        },
    });
    const optimize = b.standardOptimizeOption(.{});

    const exe = b.addExecutable(.{
        .name = "simos",
        .use_lld = true,
        .use_llvm = true,
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/main.zig"),
            .optimize = optimize,
            .target = target,
            .code_model = .kernel,
            .red_zone = false,
            .sanitize_c = .off,
        }),
    });

    exe.setLinkerScript(b.path("linker.ld"));

    const install_exe = b.addInstallArtifact(exe, .{
        .dest_dir = .{ .override = .{ .custom = "" } },
    });
    b.getInstallStep().dependOn(&install_exe.step);

    const build_iso_command = b.addSystemCommand(&.{ "sh", "-c", "./make_iso.sh" });
    build_iso_command.step.dependOn(&exe.step);

    const iso_step = b.step("iso", "Build an iso from the zig binary");
    iso_step.dependOn(&build_iso_command.step);

    const run_cmd = b.addSystemCommand(&.{ "sh", "-c", "./run.sh" });
    run_cmd.step.dependOn(iso_step);

    const run_step = b.step("run", "Build and run the ISO");
    run_step.dependOn(&run_cmd.step);
}
