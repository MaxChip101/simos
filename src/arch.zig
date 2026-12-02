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
