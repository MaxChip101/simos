pub const Mods = packed struct(u16) {
    shift: bool = false,
    ctrl: bool = false,
    alt: bool = false,
    altgr: bool = false,
    super: bool = false,
    caps_lock: bool = false,
    num_lock: bool = false,
    scroll_lock: bool = false,
    _impl: u8 = 0,
};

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

pub const KeyData = struct {
    code: Key,
    pressed: bool,
    repeat: bool = false,
    mods: Mods = .{},
};

pub const Event = struct {
    time: u64,
    source: u16,
    data: Data,

    pub const Data = union(enum) {
        key: KeyData,
        text: u21,
        motion: struct {
            dx: i32,
            dy: i32,
        },
        position: struct {
            x: u32,
            y: u32,
            max_x: u32,
            max_y: u32,
        },
        button: struct { button: u8, pressed: bool },
        wheel: struct { dx: i16, dy: i16 },
        device: struct { added: bool },
    };
};
