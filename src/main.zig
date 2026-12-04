const std = @import("std");
const mem = std.mem;
const heap = std.heap;

const builtin = @import("builtin");

const limine = @import("limine.zig");
const input = @import("input/core.zig");
const d_i8042 = @import("drivers/i8042.zig");
const d_serial_input = @import("drivers/serial_input.zig");
const Display = @import("display.zig").Display;
const memory = @import("memory.zig");
const timer = @import("timer.zig");
const arch = @import("arch.zig");

const sim = @import("sim.zig");

export var start_marker: limine.RequestStartMarker linksection(".limine_requests_start") = .{};
export var end_marker: limine.RequestsEndMarker linksection(".limine_requests_end") = .{};

export var base_revision: limine.BaseRevision linksection(".limine_requests") = .init(6);
export var framebuffer_request: limine.FramebufferRequest linksection(".limine_requests") = .{};
export var hhdm_request: limine.HhdmRequest linksection(".limine_requests") = .{};
export var memmap_request: limine.MemmapRequest linksection(".limine_requests") = .{};
export var tsc_request: limine.TscFrequencyRequest linksection(".limine_requests") = .{};
export var date_request: limine.DateAtBootRequest linksection(".limine_requests") = .{};

var client: input.Client = .{};

export fn _start() noreturn {
    if (!base_revision.isSupported()) @panic("Base revision is not supported");

    const hhdm = hhdm_request.response() orelse @panic("HHDM response was not present");
    const memmap = memmap_request.response() orelse @panic("Memmap response was not present");
    const region = memory.largestUsableRegion(memmap, hhdm.offset) orelse @panic("No usable memory");

    arch.init(hhdm.offset);

    var fba = heap.FixedBufferAllocator.init(region);
    const allocator = fba.allocator();

    const tsc_hz: ?u64 = if (tsc_request.response()) |r| r.frequency else null;
    const unix_at_boot: ?i64 = if (date_request.response()) |r| r.timestamp else null;
    timer.init(tsc_hz, unix_at_boot);

    d_i8042.init();
    d_serial_input.init();
    input.addClient(&client) catch @panic("input client");

    const fb_response = framebuffer_request.response() orelse @panic("Framebuffer response was not present");
    if (fb_response.framebuffer_count == 0) @panic("No framebuffers");
    const framebuffer = fb_response.getFramebuffers()[0];

    var display = Display.init(allocator, framebuffer) catch |err| {
        @panic(@errorName(err));
    };
    defer display.deinit(allocator);

    var last_tick = timer.nanos();
    var upd_rate: u64 = 1_000_000;
    var paused = true;

    var cursor_x = display.width / 2;
    var cursor_y = display.height / 2;

    const red = display.fromArgb(0xFFFF0000);
    const green = display.fromArgb(0xFF00FF00);
    const blue = display.fromArgb(0xFF0000FF);

    //const white = display.fromArgb(0xFFFFFF);

    var selected: u2 = 0;

    while (true) {
        while (client.poll()) |ev| {
            switch (ev.data) {
                .key => |k| {
                    if (!k.pressed) continue;
                    switch (k.code) {
                        .Minus => upd_rate +|= 10_000,
                        .Equals => upd_rate -|= 10_000,
                        .Space => paused = !paused,
                        .Enter => {
                            for (cursor_x -| 5..cursor_x +| 5) |x| {
                                for (cursor_y -| 5..cursor_y +| 5) |y| {
                                    display.setPixel(x, y, switch (selected) {
                                        0 => red,
                                        1 => green,
                                        2 => blue,
                                        else => 0x0,
                                    });
                                }
                            }
                        },
                        .@"1" => selected = 0,
                        .@"2" => selected = 1,
                        .@"3" => selected = 2,
                        .Up => cursor_y -|= 10,
                        .Down => cursor_y +|= 10,
                        .Right => cursor_x +|= 10,
                        .Left => cursor_x -|= 10,
                        else => {},
                    }
                },
                .text => |cp| {
                    _ = cp;
                },
                else => {},
            }
        }

        display.show();

        const tick = timer.nanos();
        if (!paused and (tick - last_tick >= upd_rate)) {
            last_tick = tick;
            sim.iterate(&display);
        }

        // for (cursor_x -| 5..cursor_x +| 5) |x| {
        //     for (cursor_y -| 5..cursor_y +| 5) |y| {
        //         display.setPixel(x, y, white);
        //     }
        // }

    }
}
