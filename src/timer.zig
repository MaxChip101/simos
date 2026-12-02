const io = @import("io.zig");

pub const SECONDS = 1e9;

const PIT_HZ: u64 = 1_193_182;

var tsc_per_ms: u64 = 0;
var start_tsc: u64 = 0;

/// Unix timestamp (seconds) at boot, from Limine's date-at-boot request
var boot_unix: i64 = 0;

pub inline fn rdtsc() u64 {
    var lo: u32 = undefined;
    var hi: u32 = undefined;
    asm volatile ("rdtsc"
        : [lo] "={eax}" (lo),
          [hi] "={edx}" (hi),
    );
    return (@as(u64, hi) << 32) | lo;
}

/// `tsc_hz` comes from limine's TSC frequency request. If the bootloader
/// didn't provide it, fall back to calibrating against the PIT.
pub fn init(tsc_hz: ?u64, unix_at_boot: ?i64) void {
    boot_unix = unix_at_boot orelse 0;

    if (tsc_hz) |hz| {
        if (hz >= 1000) {
            tsc_per_ms = hz / 1000;
            start_tsc = rdtsc();
            return;
        }
    }
    calibreateWithPit();
}

fn calibreateWithPit() void {
    const count: u16 = @intCast(PIT_HZ / 100); // 10 ms

    // Gate low, speaker off, then gate high to restart channel 2
    const p61 = io.inb(0x61) & 0xFC;
    io.outb(0x61, p61);
    io.outb(0x43, 0xB0); // channel 2, lo/hi byte, mode 0, binary
    io.outb(0x42, @truncate(count));
    io.outb(0x42, @truncate(count >> 8));
    io.outb(0x61, p61 | 1);

    const t0 = rdtsc();
    while (io.inb(0x61) & 0x20 == 0) {} // wait for OUT2 to go high
    const t1 = rdtsc();

    tsc_per_ms = (t1 - t0) / 10;
    start_tsc = t1;
}

pub fn nanos() u64 {
    const ticks: u128 = rdtsc() - start_tsc;
    return @intCast(ticks * 1_000_000 / tsc_per_ms);
}

pub fn unixSeconds() i64 {
    return boot_unix + @as(i64, @intCast(nanos() / 1_000_000_000));
}
