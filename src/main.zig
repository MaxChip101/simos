const std = @import("std");
const mem = std.mem;
const heap = std.heap;

const builtin = @import("builtin");

const limine = @import("limine.zig");
const keyboard = @import("keyboard.zig");
const dp = @import("display.zig");
const memory = @import("memory.zig");
const timer = @import("timer.zig");

export var start_marker: limine.RequestStartMarker linksection(".limine_requests_start") = .{};
export var end_marker: limine.RequestsEndMarker linksection(".limine_requests_end") = .{};

export var base_revision: limine.BaseRevision linksection(".limine_requests") = .init(3);
export var framebuffer_request: limine.FramebufferRequest linksection(".limine_requests") = .{};
export var hhdm_request: limine.HhdmRequest linksection(".limine_requests") = .{};
export var memmap_request: limine.MemmapRequest linksection(".limine_requests") = .{};
export var tsc_request: limine.TscFrequencyRequest linksection(".limine_requests") = .{};
export var date_request: limine.DateAtBootRequest linksection(".limine_requests") = .{};

fn hcf() noreturn {
    while (true) {
        switch (builtin.cpu.arch) {
            .x86_64 => asm volatile ("cli; hlt"),
            .aarch64 => asm volatile ("wfi"),
            .riscv64 => asm volatile ("wfi"),
            .loongarch64 => asm volatile ("idle 0"),
            else => unreachable,
        }
    }
}

export fn _start() noreturn {
    if (!base_revision.isSupported()) @panic("Base revision is not supported");

    const hhdm = hhdm_request.response() orelse @panic("HHDM response was not present");
    const memmap = memmap_request.response() orelse @panic("Memmap response was not present");
    const region = memory.largestUsableRegion(memmap, hhdm.offset) orelse @panic("No usable memory");

    var fba = heap.FixedBufferAllocator.init(region);
    const allocator = fba.allocator();

    const tsc_hz: ?u64 = if (tsc_request.response()) |r| r.frequency else null;
    const unix_at_boot: ?i64 = if (date_request.response()) |r| r.timestamp else null;
    timer.init(tsc_hz, unix_at_boot);

    const fb_response = framebuffer_request.response() orelse @panic("Framebuffer response was not present");
    if (fb_response.framebuffer_count == 0) @panic("No framebuffers");
    const framebuffer = fb_response.getFramebuffers()[0];

    const display = dp.Display.init(allocator, framebuffer) catch |err| {
        @panic(@errorName(err));
    };

    var x: usize = 0;
    var y: usize = 0;

    while (true) {
        while (keyboard.poll()) |ev| {
            if (!ev.pressed) continue;

            switch (ev.key) {
                .Left => {
                    if (x >= 10) x -= 10;
                },
                .Right => {
                    if (x + 18 < display.width) x += 10;
                },
                .Up => {
                    if (y >= 10) y -= 10;
                },
                .Down => {
                    if (y + 18 < display.height) y += 10;
                },
                else => {},
            }

            // ARGB color format
            const color: u32 = 0xFFFF0000;
            const n_color = display.fromArgb(color);
            for (0..8) |dy| {
                for (0..8) |dx| {
                    display.setPixel(dx + x, dy + y, n_color);
                }
            }
            display.show();
        }
    }
}
