const builtin = @import("builtin");
const arch = @import("arch.zig");

pub const Key = enum(u16) {
    None = 0x0000,

    Escape = 0x01,
    @"1" = 0x02,
    @"2" = 0x03,
    @"3" = 0x04,
    @"4" = 0x05,
    @"5" = 0x06,
    @"6" = 0x07,
    @"7" = 0x08,
    @"8" = 0x09,
    @"9" = 0x0A,
    @"0" = 0x0B,
    Minus = 0x0C,
    Equals = 0x0D,
    Backspace = 0x0E,
    Tab = 0x0F,
    Q = 0x10,
    W = 0x11,
    E = 0x12,
    R = 0x13,
    T = 0x14,
    Y = 0x15,
    U = 0x16,
    I = 0x17,
    O = 0x18,
    P = 0x19,
    LeftBracket = 0x1A,
    RightBracket = 0x1B,
    Enter = 0x1C,
    LeftCtrl = 0x1D,
    A = 0x1E,
    S = 0x1F,
    D = 0x20,
    F = 0x21,
    G = 0x22,
    H = 0x23,
    J = 0x24,
    K = 0x25,
    L = 0x26,
    Semicolon = 0x27,
    Apostrophe = 0x28,
    Grave = 0x29,
    LeftShift = 0x2A,
    Backslash = 0x2B,
    Z = 0x2C,
    X = 0x2D,
    C = 0x2E,
    V = 0x2F,
    B = 0x30,
    N = 0x31,
    M = 0x32,
    Comma = 0x33,
    Period = 0x34,
    Slash = 0x35,
    RightShift = 0x36,
    KeypadStar = 0x37,
    LeftAlt = 0x38,
    Space = 0x39,
    CapsLock = 0x3A,
    F1 = 0x3B,
    F2 = 0x3C,
    F3 = 0x3D,
    F4 = 0x3E,
    F5 = 0x3F,
    F6 = 0x40,
    F7 = 0x41,
    F8 = 0x42,
    F9 = 0x43,
    F10 = 0x44,
    NumLock = 0x45,
    ScrollLock = 0x46,
    Keypad7 = 0x47,
    Keypad8 = 0x48,
    Keypad9 = 0x49,
    KeypadMinus = 0x4A,
    Keypad4 = 0x4B,
    Keypad5 = 0x4C,
    Keypad6 = 0x4D,
    KeypadPlus = 0x4E,
    Keypad1 = 0x4F,
    Keypad2 = 0x50,
    Keypad3 = 0x51,
    Keypad0 = 0x52,
    KeypadDot = 0x53,
    F11 = 0x57,
    F12 = 0x58,

    KeypadEnter = 0x801C,
    RightCtrl = 0x801D,
    KeypadSlash = 0x8035,
    PrintScreen = 0x8037,
    RightAlt = 0x8038,
    Home = 0x8047,
    Up = 0x8048,
    PageUp = 0x8049,
    Left = 0x804B,
    Right = 0x804D,
    End = 0x804F,
    Down = 0x8050,
    PageDown = 0x8051,
    Insert = 0x8052,
    Delete = 0x8053,
    LeftSuper = 0x805B,
    RightSuper = 0x805C,
    Menu = 0x805D,

    Pause = 0x4000,
    _,

    const base_lut: [256]Key = blk: {
        var table = [_]Key{.None} ** 256;
        for (@typeInfo(Key).@"enum".fields) |field| {
            if (field.value < 256) {
                table[field.value] = @enumFromInt(field.value);
            }
        }
        break :blk table;
    };

    const e0_lut: [256]Key = blk: {
        var table = [_]Key{.None} ** 256;
        for (@typeInfo(Key).@"enum".fields) |field| {
            if (field.value >= 0x8000 and field.value < 0x8100) {
                table[field.value & 0xFF] = @enumFromInt(field.value);
            }
        }
        break :blk table;
    };

    pub fn fromScanCode(code: u8, prefix: u16) Key {
        return switch (prefix) {
            0x0000 => base_lut[code],
            0x8000 => e0_lut[code],
            else => .None,
        };
    }
};

pub const KeyEvent = struct {
    key: Key,
    ascii: ?u8,
    pressed: bool,
};

const normal = "\x00\x1b1234567890-=\x08\tqwertyuiop[]\n\x00asdfghjkl;'`\x00\\zxcvbnm,./\x00*\x00 ";
const shifted = "\x00\x1b!@#$%^&*()_+\x08\tQWERTYUIOP{}\n\x00ASDFGHJKL:\"~\x00|ZXCVBNM<>?\x00*\x00 ";

var shift_left = false;
var shift_right = false;
var e0_prefix = false;
var e1_remaining: u8 = 0;

fn isShifted() bool {
    return shift_left or shift_right;
}

pub fn poll() ?KeyEvent {
    return switch (builtin.cpu.arch) {
        .x86_64 => pollPs2(),
        else => pollSerial(),
    };
}

pub fn pollSerial() ?KeyEvent {
    var c = arch.pollInput() orelse return null;
    if (c == '\r') c = '\n';
    if (c == 0x7f) c = 0x08; // DEL -> backspace
    const key: Key = switch (c) {
        '\n' => .Enter,
        0x08 => .Backspace,
        '\t' => .Tab,
        ' ' => .Space,
        0x1b => .Escape,
        else => .None,
    };
    return .{ .key = key, .ascii = c, .pressed = true };
}

pub fn pollPs2() ?KeyEvent {
    const io = arch.impl;
    if (io.inb(0x64) & 1 == 0) return null;
    const sc = io.inb(0x60);

    // drain multi-byte pause sequence (0xE1 followed by 5 bytes)
    if (e1_remaining > 0) {
        e1_remaining -= 1;
        if (e1_remaining == 0) {
            return .{ .key = .Pause, .ascii = null, .pressed = true };
        }
        return null;
    }

    if (sc == 0xE1) {
        e1_remaining = 5;
        return null;
    }

    if (sc == 0xE0) {
        e0_prefix = true;
        return null;
    }

    const released = (sc & 0x80) != 0;
    const pressed = !released;
    const code = sc & 0x7F;
    const is_e0 = e0_prefix;
    e0_prefix = false;

    if (is_e0) {
        if (code == 0x2A or code == 0x36) return null;

        const key = Key.fromScanCode(code, 0x8000);
        if (key == .None) return null;
        return .{ .key = key, .ascii = null, .pressed = pressed };
    }

    // left shift
    if (code == 0x2A) {
        shift_left = pressed;
        return .{ .key = .LeftShift, .ascii = null, .pressed = pressed };
    }
    // right shift
    if (code == 0x36) {
        shift_right = pressed;
        return .{ .key = .RightShift, .ascii = null, .pressed = pressed };
    }

    const key = Key.fromScanCode(code, 0x0000);
    var ascii: ?u8 = null;
    if (pressed and code < normal.len) {
        const c = if (isShifted()) shifted[code] else normal[code];
        if (c != 0) ascii = c;
    }

    if (key == .None and ascii == null) return null;
    return .{ .key = key, .ascii = ascii, .pressed = pressed };
}
