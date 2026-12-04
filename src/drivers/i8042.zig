const builtin = @import("builtin");
const arch = @import("../arch.zig");
const input = @import("../input/core.zig");
const Key = input.Key;

var device: input.Device = .{
    .name = "i8042 keyboard",
    .caps = .{ .keyboard = true },
    .use_keymap = true,
    .poll_fn = poll,
};

var e0_prefix = false;
var e1_remaining: u8 = 0;

pub fn init() void {
    if (comptime builtin.cpu.arch == .x86_64) {
        initX86();
    }
}

fn initX86() void {
    const io = arch.impl;
    // Throw away anything the firmware left in the output buffer.
    var n: u8 = 0;
    while (n < 16 and (io.inb(0x64) & 1) != 0) : (n += 1) _ = io.inb(0x60);
    input.register(&device) catch {};
}

fn poll(_: *input.Device) void {
    if (comptime builtin.cpu.arch == .x86_64) drain();
}

fn drain() void {
    const io = arch.impl;
    var budget: u8 = 32;
    while (budget > 0) : (budget -= 1) {
        const status = io.inb(0x64);
        if ((status & 1) == 0) return;
        const sc = io.inb(0x60);
        if ((status & 0x20) != 0) continue; // mouse byte, not ours
        handle(sc);
    }
}

fn press(key: Key, pressed: bool) void {
    device.report(.{ .key = .{ .code = key, .pressed = pressed } });
}

fn handle(sc: u8) void {
    // Pause: E1 1D 45 E1 9D C5, with no release code.
    if (e1_remaining > 0) {
        e1_remaining -= 1;
        if (e1_remaining == 0) {
            press(.Pause, true);
            press(.Pause, false);
        }
        return;
    }
    if (sc == 0xE1) {
        e1_remaining = 5;
        return;
    }
    if (sc == 0xE0) {
        e0_prefix = true;
        return;
    }

    const pressed = (sc & 0x80) == 0;
    const code = sc & 0x7F;
    const is_e0 = e0_prefix;
    e0_prefix = false;

    if (is_e0) {
        if (code == 0x2A or code == 0x36) return; // fake shifts around PrintScreen/arrows
        const key = Key.fromScanCode(code, 0x8000);
        if (key == .None) return;
        press(key, pressed);
        return;
    }

    const key = Key.fromScanCode(code, 0x0000);
    if (key == .None) return;
    press(key, pressed);
}
