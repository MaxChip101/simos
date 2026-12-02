const UART_PHYS: usize = 0x0900_0000;
const DR = 0x00;
const FR = 0x18;
const FR_TXFF: u32 = 1 << 5;
const FR_RXFE: u32 = 1 << 4;

var base: usize = 0;

inline fn reg(off: usize) *volatile u32 {
    return @ptrFromInt(base + off);
}

pub fn init(hhdm: usize) void {
    base = hhdm + UART_PHYS;
}

pub fn serialWrite(byte: u8) void {
    if (base == 0) return;
    while (reg(FR).* & FR_TXFF != 0) {}
    reg(DR).* = byte;
}

pub fn pollInput() ?u8 {
    if (base == 0) return null;
    if (reg(FR).* & FR_RXFE != 0) return null;
    return @truncate(reg(DR).*);
}

pub fn disableInterrupts() void {
    asm volatile ("msr daifset, #0xf" ::: .{ .memory = true });
}

pub fn halt() noreturn {
    while (true) asm volatile ("wfi");
}

pub inline fn counter() u64 {
    return asm volatile ("mrs %[v], cntvct_el0"
        : [v] "=r" (-> u64),
    );
}

pub fn counterHz() u64 {
    return asm volatile ("mrs %[v], cntfrq_el0"
        : [v] "=r" (-> u64),
    );
}
