const std = @import("std");
const mem = std.mem;

const limine = @import("limine.zig");

pub const Display = struct {
    fb: [*]volatile u8,
    back: []u8,
    prev: []u8,
    width: usize,
    height: usize,
    pitch: usize,
    bpp_bytes: usize,
    r_shift: u5,
    g_shift: u5,
    b_shift: u5,
    r_scale: u5,
    g_scale: u5,
    b_scale: u5,

    const Self = @This();

    pub fn init(allocator: mem.Allocator, framebuffer: *const limine.Framebuffer) !Self {
        const pitch: usize = @intCast(framebuffer.pitch);
        const height: usize = @intCast(framebuffer.height);
        const back = try allocator.alloc(u8, height * pitch);
        @memset(back, 0);
        const prev = try allocator.alloc(u8, height * pitch);
        @memset(back, 0);

        return .{
            .fb = @ptrCast(framebuffer.address),
            .back = back,
            .prev = prev,
            .width = @intCast(framebuffer.width),
            .height = height,
            .pitch = pitch,
            .bpp_bytes = @max(1, @as(usize, @intCast(framebuffer.bpp / 8))),
            .r_shift = @intCast(@min(framebuffer.red_mask_shift, 31)),
            .g_shift = @intCast(@min(framebuffer.green_mask_shift, 31)),
            .b_shift = @intCast(@min(framebuffer.blue_mask_shift, 31)),
            .r_scale = if (framebuffer.red_mask_size < 8) @intCast(8 - framebuffer.red_mask_size) else 0,
            .g_scale = if (framebuffer.green_mask_size < 8) @intCast(8 - framebuffer.green_mask_size) else 0,
            .b_scale = if (framebuffer.blue_mask_size < 8) @intCast(8 - framebuffer.blue_mask_size) else 0,
        };
    }

    pub fn deinit(self: *Self, allocator: mem.Allocator) void {
        allocator.free(self.back);
        allocator.free(self.prev);
    }

    pub fn fromArgb(self: *const Self, argb: u32) u32 {
        const r: u32 = ((argb >> 16) & 0xFF) >> self.r_scale;
        const g: u32 = ((argb >> 8) & 0xFF) >> self.g_scale;
        const b: u32 = (argb & 0xFF) >> self.b_scale;
        return (r << self.r_shift) | (g << self.g_shift) | (b << self.b_shift);
    }

    pub fn nativeToArgb(self: *const Self, native: u32) u32 {
        const r_raw = (native >> self.r_shift) & 0xFF;
        const g_raw = (native >> self.g_shift) & 0xFF;
        const b_raw = (native >> self.b_shift) & 0xFF;

        const r: u32 = (r_raw << self.r_scale) & 0xFF;
        const g: u32 = (g_raw << self.g_scale) & 0xFF;
        const b: u32 = (b_raw << self.b_scale) & 0xFF;

        const a: u32 = 0xFF;

        return (a << 24) | (r << 16) | (g << 8) | b;
    }

    pub inline fn setPixel(self: *const Display, x: usize, y: usize, native_color: u32) void {
        if (x >= self.width or y >= self.height) return;
        const idx = y * self.pitch + x * self.bpp_bytes;

        for (0..self.bpp_bytes) |i| {
            const shift: u5 = @intCast(@min(i * 8, 24));
            self.back[idx + i] = @truncate(native_color >> shift);
        }
    }

    pub inline fn getPixel(self: *const Display, x: usize, y: usize) u32 {
        if (x >= self.width or y >= self.height) return 0;
        const idx = y * self.pitch + x * self.bpp_bytes;

        var color: u32 = 0;
        for (0..self.bpp_bytes) |i| {
            const shift: u5 = @intCast(@min(i * 8, 24));
            color |= @as(u32, self.fb[idx + i]) << shift;
        }
        return color;
    }

    pub inline fn getPrevPixel(self: *const Display, x: usize, y: usize) u32 {
        if (x >= self.width or y >= self.height) return 0;
        const idx = y * self.pitch + x * self.bpp_bytes;
        var color: u32 = 0;
        for (0..self.bpp_bytes) |i| {
            const shift: u5 = @intCast(@min(i * 8, 24));
            color |= @as(u32, self.prev[idx + i]) << shift;
        }
        return color;
    }

    // for drawing the cursor straight to the screen
    pub inline fn setFbPixel(self: *const Display, x: usize, y: usize, native: u32) void {
        if (x >= self.width or y >= self.height) return;
        const idx = y * self.pitch + x * self.bpp_bytes;
        for (0..self.bpp_bytes) |i| {
            const shift: u5 = @intCast(@min(i * 8, 24));
            self.fb[idx + i] = @truncate(native >> shift);
        }
    }

    pub fn clearFB(self: *const Display) void {
        @memset(self.fb, 0);
    }

    pub fn clearBack(self: *const Display) void {
        @memset(self.back, 0);
    }

    pub fn clearPrev(self: *const Display) void {
        @memset(self.prev, 0);
    }

    pub fn show(self: *const Display) void {
        @memcpy(self.fb[0..self.back.len], self.back);
    }
};
