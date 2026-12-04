const limine = @import("limine.zig");

/// Returns the largest USABLE region of the memory map as a slice mapped
/// through the higher-half direct map. Hand this to a FixedBufferAllocator.
pub fn largestUsableRegion(memmap: *const limine.MemmapResponse, hhdm_offset: u64) ?[]u8 {
    var best: ?*limine.MemmapEntry = null;

    for (memmap.getEntries()) |entry| {
        if (entry.type != .usable) continue;
        if (best == null or entry.length > best.?.length) best = entry;
    }

    const e = best orelse return null;
    const ptr: [*]u8 = @ptrFromInt(e.base + hhdm_offset);
    return ptr[0..e.length];
}
