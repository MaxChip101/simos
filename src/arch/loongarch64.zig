const UART_PHYS: usize = 0x1fe0_01e0;
const THR = 0;
const LSR = 5;
const LSR_DR: u8 = 0x01;
const LSR_THRE: u8 = 0x20;

var base: usize = 0;

inline fn reg(off: usize) *volatile u8 {
    return @ptrFromInt(base + off);
}

pub fn init(hhdm: usize) void {
    base = hhdm + UART_PHYS;
}

pub fn serialWrite(byte: u8) void {
    if (base == 0) return;
    while (reg(LSR).* & LSR_THRE == 0) {}
    reg(THR).* = byte;
}

pub fn pollInput() ?u8 {
    if (base == 0) return null;
    if (reg(LSR).* & LSR_DR == 0) return null;
    return reg(THR).*;
}

pub fn disableInterrupts() void {
    asm volatile ("csrxchg %[v], %[m], 0x0"
        :
        : [v] "r" (@as(usize, 0)),
          [m] "r" (@as(usize, 4)),
        : .{ .memory = true });
}

pub fn halt() noreturn {
    while (true) asm volatile ("idle 0");
}

pub inline fn counter() u64 {
    return asm volatile ("rdtime.d %[v], $zero"
        : [v] "=r" (-> u64),
    );
}

pub fn counterHz() u64 {
    return 100_000_000; // QEMU virt
}
