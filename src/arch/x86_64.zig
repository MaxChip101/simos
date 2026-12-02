const COM1: u16 = 0x3F8;

pub inline fn outb(port: u16, value: u8) void {
    asm volatile ("outb %[v], %[p]"
        :
        : [v] "{al}" (value),
          [p] "{dx}" (port),
    );
}

pub inline fn inb(port: u16) u8 {
    return asm volatile ("inb %[p], %[r]"
        : [r] "={al}" (-> u8),
        : [p] "{dx}" (port),
    );
}

pub fn init(hhdm: usize) void {
    _ = hhdm;
    outb(COM1 + 1, 0x00);
    outb(COM1 + 3, 0x80);
    outb(COM1 + 0, 0x01);
    outb(COM1 + 1, 0x00);
    outb(COM1 + 3, 0x03);
    outb(COM1 + 2, 0xC7);
    outb(COM1 + 4, 0x0B);
}

pub fn serialWrite(byte: u8) void {
    while (inb(COM1 + 5) & 0x20 == 0) {}
    outb(COM1, byte);
}

pub fn pollInput() ?u8 {
    if (inb(COM1 + 5) & 1 == 0) return null;
    return inb(COM1);
}

pub fn disableInterrupts() void {
    asm volatile ("cli" ::: .{ .memory = true });
}

pub fn halt() noreturn {
    while (true) asm volatile ("hlt");
}

pub inline fn counter() u64 {
    var lo: u32 = undefined;
    var hi: u32 = undefined;
    asm volatile ("rdtsc"
        : [lo] "={eax}" (lo),
          [hi] "={edx}" (hi),
    );
    return (@as(u64, hi) << 32) | lo;
}

/// PIT calibration fallback, returns Hz.
pub fn counterHz() u64 {
    const count: u16 = @intCast(1_193_182 / 100); // 10 ms
    const p61 = inb(0x61) & 0xFC;
    outb(0x61, p61);
    outb(0x43, 0xB0);
    outb(0x42, @truncate(count));
    outb(0x42, @truncate(count >> 8));
    outb(0x61, p61 | 1);
    const t0 = counter();
    while (inb(0x61) & 0x20 == 0) {}
    const t1 = counter();
    return (t1 - t0) * 100;
}
