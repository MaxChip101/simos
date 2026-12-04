const builtin = @import("builtin");

pub const impl = switch (builtin.cpu.arch) {
    .x86_64 => @import("arch/x86_64.zig"),
    .aarch64 => @import("arch/aarch64.zig"),
    .riscv64 => @import("arch/riscv64.zig"),
    .loongarch64 => @import("arch/loongarch64.zig"),
    else => @compileError("unsupported architecture"),
};

pub const init = impl.init;
pub const serialWrite = impl.serialWrite;
pub const pollInput = impl.pollInput;
pub const disableInterrupts = impl.disableInterrupts;
pub const halt = impl.halt;
pub const counter = impl.counter;
pub const counterHz = impl.counterHz;

pub inline fn mb() void {
    switch (builtin.cpu.arch) {
        .x86_64 => asm volatile ("mfence" ::: .{ .memory = true }),
        .aarch64 => asm volatile ("dmb sy" ::: .{ .memory = true }),
        .riscv64 => asm volatile ("fence iorw, iorw" ::: .{ .memory = true }),
        .loongarch64 => asm volatile ("dbar 0" ::: .{ .memory = true }),
        else => @compileError("unsupported arch"),
    }
}
