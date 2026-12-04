const arch = @import("arch.zig");

pub const SECONDS = 1e9;

const PIT_HZ: u64 = 1_193_182;

var counter_hz: u64 = 0;
var start: u64 = 0;
var boot_unix: i64 = 0;

/// `hz_hint` is Limine's TSC frequency on x86; null elsewhere or if absent.
pub fn init(hz_hint: ?u64, unix_at_boot: ?i64) void {
    boot_unix = unix_at_boot orelse 0;
    counter_hz = if (hz_hint) |hz| (if (hz >= 1000) hz else arch.counterHz()) else arch.counterHz();
    start = arch.counter();
}

pub fn nanos() u64 {
    const ticks: u128 = arch.counter() - start;
    return @intCast(ticks * 1_000_000_000 / counter_hz);
}

pub fn unixSeconds() i64 {
    return boot_unix + @as(i64, @intCast(nanos() / 1_000_000_000));
}
