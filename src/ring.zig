const std = @import("std");

pub fn Ring(comptime T: type, comptime N: usize) type {
    comptime std.debug.assert(std.math.isPowerOfTwo(N));
    return struct {
        buf: [N]T = undefined,
        head: std.atomic.Value(usize) = .init(0), // consumer
        tail: std.atomic.Value(usize) = .init(0), // producer
        dropped: usize = 0,

        pub fn push(self: *@This(), v: T) bool {
            const t = self.tail.load(.monotonic);
            const h = self.head.load(.acquire);
            if (t -% h == N) {
                self.dropped +%= 1;
                return false;
            }
            self.buf[t & (N - 1)] = v;
            self.tail.store(t +% 1, .release);
            return true;
        }
        pub fn pop(self: *@This()) ?T {
            const h = self.head.load(.monotonic);
            const t = self.tail.load(.acquire);
            if (h == t) return null;
            const v = self.buf[h & (N - 1)];
            self.head.store(h +% 1, .release);
            return v;
        }
    };
}
