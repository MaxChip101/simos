const std = @import("std");
const timer = @import("../timer.zig");
const event = @import("event.zig");
const keymap = @import("keymap.zig");
const Ring = @import("../ring.zig").Ring;

pub const Event = event.Event;
pub const Key = event.Key;
pub const Mods = event.Mods;

pub const max_devices = 8;
pub const max_clients = 8;

pub const Caps = packed struct(u8) {
    keyboard: bool = false,
    pointer: bool = false,
    touch: bool = false,
    gamepad: bool = false,
    _p: u4 = 0,
};

/// An input source. Drivers own the storage (a `var` at file scope) and register it.
pub const Device = struct {
    name: []const u8,
    caps: Caps,
    /// true: core turns key presses into .text via the keymap.
    /// false: the driver emits .text itself (serial).
    use_keymap: bool = false,
    poll_fn: ?*const fn (*Device) void = null,
    ctx: ?*anyopaque = null,
    id: u16 = 0,
    raw: Ring(Event, 128) = .{},

    /// Call from the driver's poll function or IRQ handler (this device is the only producer).
    pub fn report(self: *Device, data: Event.Data) void {
        _ = self.raw.push(.{ .time = timer.nanos(), .source = self.id, .data = data });
    }
};

/// A consumer of events (kernel console, a guest, ...). Allocate it as a global or in the guest's memory.
pub const Client = struct {
    ring: Ring(Event, 256) = .{},
    want_text: bool = true,

    /// SDL-style: just call in a loop. Pumps the devices itself when its queue is empty.
    pub fn poll(self: *Client) ?Event {
        if (self.ring.pop()) |e| return e;
        pump();
        return self.ring.pop();
    }
};

var devices: [max_devices]*Device = undefined;
var device_count: usize = 0;
var clients: [max_clients]*Client = undefined;
var client_count: usize = 0;

var key_state = std.StaticBitSet(0x10000).initEmpty();
var locks: Mods = .{}; // only caps/num/scroll are used

pub fn register(d: *Device) error{TooManyDevices}!void {
    if (device_count == max_devices) return error.TooManyDevices;
    d.id = @intCast(device_count);
    devices[device_count] = d;
    device_count += 1;
    d.report(.{ .device = .{ .added = true } });
}

pub fn addClient(c: *Client) error{TooManyClients}!void {
    if (client_count == max_clients) return error.TooManyClients;
    clients[client_count] = c;
    client_count += 1;
}

/// Like SDL_GetKeyboardState.
pub fn isDown(key: Key) bool {
    return key_state.isSet(@intFromEnum(key));
}

pub fn mods() Mods {
    var m = locks;
    m.shift = isDown(.LeftShift) or isDown(.RightShift);
    m.ctrl = isDown(.LeftCtrl) or isDown(.RightCtrl);
    m.alt = isDown(.LeftAlt) or isDown(.RightAlt);
    m.super = isDown(.LeftSuper) or isDown(.RightSuper);
    return m;
}

/// Drain every device into every client. Called by Client.poll, or call it yourself.
pub fn pump() void {
    for (devices[0..device_count]) |d| {
        if (d.poll_fn) |f| f(d);
        while (d.raw.pop()) |ev| dispatch(d, ev);
    }
}

fn deliver(ev: Event) void {
    const is_text = std.meta.activeTag(ev.data) == .text;
    for (clients[0..client_count]) |c| {
        if (is_text and !c.want_text) continue;
        _ = c.ring.push(ev);
    }
}

fn dispatch(d: *Device, ev: Event) void {
    var e = ev;
    switch (e.data) {
        .key => |*k| {
            const idx: usize = @intFromEnum(k.code);
            if (k.pressed) {
                if (key_state.isSet(idx)) {
                    k.repeat = true; // hardware auto-repeat (PS/2 resends make codes)
                } else {
                    key_state.set(idx);
                    switch (k.code) {
                        .CapsLock => locks.caps_lock = !locks.caps_lock,
                        .NumLock => locks.num_lock = !locks.num_lock,
                        .ScrollLock => locks.scroll_lock = !locks.scroll_lock,
                        else => {},
                    }
                }
            } else {
                key_state.unset(idx);
            }
            k.mods = mods();
            deliver(e);

            if (k.pressed and d.use_keymap) {
                if (keymap.translate(k.code, k.mods)) |cp| {
                    deliver(.{ .time = e.time, .source = e.source, .data = .{ .text = cp } });
                }
            }
        },
        else => deliver(e),
    }
}
