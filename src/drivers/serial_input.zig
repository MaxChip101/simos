const arch = @import("../arch.zig");
const timer = @import("../timer.zig");
const input = @import("../input/core.zig");
const Key = input.Key;

var device: input.Device = .{
    .name = "serial console",
    .caps = .{ .keyboard = true },
    .use_keymap = false, // we emit .text ourselves
    .poll_fn = poll,
};

const State = enum { ground, esc, csi, ss3 };
const esc_timeout_ns: u64 = 50_000_000;

var state: State = .ground;
var esc_at: u64 = 0;
var params = [2]u16{ 0, 0 };
var pidx: usize = 0;
var utf8_need: u8 = 0;
var utf8_cp: u32 = 0;

pub fn init() void {
    input.register(&device) catch {};
}

fn poll(d: *input.Device) void {
    var n: usize = 0;
    while (n < 64) : (n += 1) {
        const c = arch.pollInput() orelse break;
        feed(d, c);
    }
    // A lone ESC never gets a follow-up byte, so resolve it by timeout.
    if (state == .esc and timer.nanos() -% esc_at > esc_timeout_ns) {
        state = .ground;
        tap(d, .Escape);
        d.report(.{ .text = 0x1b });
    }
}

/// Serial has no key-up, so synthesize press + release.
fn tap(d: *input.Device, key: Key) void {
    d.report(.{ .key = .{ .code = key, .pressed = true } });
    d.report(.{ .key = .{ .code = key, .pressed = false } });
}

fn tapText(d: *input.Device, key: Key, cp: u21) void {
    tap(d, key);
    d.report(.{ .text = cp });
}

fn feed(d: *input.Device, c: u8) void {
    switch (state) {
        .ground => ground(d, c),
        .esc => switch (c) {
            '[' => {
                state = .csi;
                params = .{ 0, 0 };
                pidx = 0;
            },
            'O' => state = .ss3,
            else => {
                // ESC followed by something else: emit Escape and reprocess the byte.
                state = .ground;
                tapText(d, .Escape, 0x1b);
                ground(d, c);
            },
        },
        .csi => switch (c) {
            '0'...'9' => {
                params[pidx] = params[pidx] *| 10 +| (c - '0');
            },
            ';' => {
                if (pidx < 1) pidx += 1;
            },
            0x40...0x7e => {
                state = .ground;
                const key = csiKey(c, params[0]);
                if (key != .None) tap(d, key);
            },
            else => {},
        },
        .ss3 => {
            state = .ground;
            const key = ss3Key(c);
            if (key != .None) tap(d, key);
        },
    }
}

fn ground(d: *input.Device, c: u8) void {
    if (utf8_need > 0) {
        if ((c & 0xC0) == 0x80) {
            utf8_cp = (utf8_cp << 6) | (c & 0x3F);
            utf8_need -= 1;
            if (utf8_need == 0 and utf8_cp <= 0x10FFFF) {
                d.report(.{ .text = @intCast(utf8_cp) });
            }
            return;
        }
        utf8_need = 0; // malformed sequence: drop it and handle this byte normally
    }

    switch (c) {
        0x1b => {
            state = .esc;
            esc_at = timer.nanos();
        },
        0x08, 0x7f => tapText(d, .Backspace, 0x08),
        '\r', '\n' => tapText(d, .Enter, '\n'),
        '\t' => tapText(d, .Tab, '\t'),
        0x20...0x7e => d.report(.{ .text = c }),
        0x00...0x07, 0x0b...0x0c, 0x0e...0x1a, 0x1c...0x1f => d.report(.{ .text = c }),
        0x80...0xff => {
            if (c >= 0xF0 and c <= 0xF7) {
                utf8_need = 3;
                utf8_cp = c & 0x07;
            } else if (c >= 0xE0 and c <= 0xEF) {
                utf8_need = 2;
                utf8_cp = c & 0x0F;
            } else if (c >= 0xC0 and c <= 0xDF) {
                utf8_need = 1;
                utf8_cp = c & 0x1F;
            }
        },
    }
}

fn csiKey(final: u8, p: u16) Key {
    return switch (final) {
        'A' => .Up,
        'B' => .Down,
        'C' => .Right,
        'D' => .Left,
        'H' => .Home,
        'F' => .End,
        '~' => switch (p) {
            1, 7 => .Home,
            2 => .Insert,
            3 => .Delete,
            4, 8 => .End,
            5 => .PageUp,
            6 => .PageDown,
            11 => .F1,
            12 => .F2,
            13 => .F3,
            14 => .F4,
            15 => .F5,
            17 => .F6,
            18 => .F7,
            19 => .F8,
            20 => .F9,
            21 => .F10,
            23 => .F11,
            24 => .F12,
            else => .None,
        },
        else => .None,
    };
}

fn ss3Key(c: u8) Key {
    return switch (c) {
        'A' => .Up,
        'B' => .Down,
        'C' => .Right,
        'D' => .Left,
        'H' => .Home,
        'F' => .End,
        'P' => .F1,
        'Q' => .F2,
        'R' => .F3,
        'S' => .F4,
        else => .None,
    };
}
