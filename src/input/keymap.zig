const std = @import("std");
const event = @import("event.zig");
const Key = event.Key;
const Mods = event.Mods;

const normal = "\x00\x1b1234567890-=\x08\tqwertyuiop[]\n\x00asdfghjkl;'`\x00\\zxcvbnm,./\x00*\x00 ";
const shifted = "\x00\x1b!@#$%^&*()_+\x08\tQWERTYUIOP{}\n\x00ASDFGHJKL:\"~\x00|ZXCVBNM<>?\x00*\x00 ";
const keypad = "789-456+1230."; // scancodes 0x47..0x53

comptime {
    std.debug.assert(normal.len == shifted.len);
    std.debug.assert(keypad.len == 0x53 - 0x47 + 1);
}

/// Physical key + modifiers -> codepoint (US QWERTY). Null if the key types nothing.
pub fn translate(key: Key, m: Mods) ?u21 {
    if (m.alt or m.super) return null;

    const v: usize = @intFromEnum(key);
    var c: u8 = 0;

    switch (key) {
        .KeypadEnter => c = '\n',
        .KeypadSlash => c = '/',
        else => {
            if (v >= 0x47 and v <= 0x53) {
                const ch = keypad[v - 0x47];
                const is_nav = (ch >= '0' and ch <= '9') or ch == '.';
                if (is_nav and !m.num_lock) return null;
                c = ch;
            } else if (v < normal.len) {
                const is_letter = normal[v] >= 'a' and normal[v] <= 'z';
                const use_shift = if (is_letter) (m.shift != m.caps_lock) else m.shift;
                c = if (use_shift) shifted[v] else normal[v];
            }
        },
    }

    if (c == 0) return null;

    if (m.ctrl and (std.ascii.isAlphabetic(c) or c == '[' or c == '\\' or c == ']')) {
        return c & 0x1f;
    }
    return c;
}
