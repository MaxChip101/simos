const Display = @import("display.zig").Display;

pub fn iterate(display: *Display) void {
    @memcpy(display.prev, display.back);
    // colors can mix when overlapped
    // colors under certain circumstances can die
    // the color's value determines its strength of its operation

    // blue and red are repelled by themselves but attracted to the opposite
    // red moves away from other red colors
    // green borrows the attributes of the color that takes up the most cells near it
    // if a cell has no neighbors then it will disperse 20% of its values to its neighbors

    for (0..display.height) |y| {
        for (0..display.width) |x| {
            cellFunction(display, x, y);
        }
    }
}

fn cellFunction(display: *Display, cell_x: usize, cell_y: usize) void {
    const cells = getSurounding(display, cell_x, cell_y);
    const main_cell = cells[4];
    var main_cols = getU8ColorSlice(main_cell);

    if (main_cell & 0x00FFFFFF == 0) return;

    var any = false;
    for (cells) |cell| {
        if (cell & 0x00FFFFFF != 0) any = true;
    }

    if (!any) {
        // disperse
        main_cols[1] = @intCast(@as(u32, main_cols[1]) * 80 / 100); // red
        main_cols[2] = @intCast(@as(u32, main_cols[2]) * 80 / 100); // green
        main_cols[3] = @intCast(@as(u32, main_cols[3]) * 80 / 100); // blue
    } else {
        // 2. Red and Blue charge logic (Repel self, attract opposite)
        // Red (cols[1]) and Blue (cols[3]) shift based on neighbors
        var red_force: i32 = 0;
        var blue_force: i32 = 0;

        // Track which color dominates for Green's mimicry
        var total_r: u32 = 0;
        var total_g: u32 = 0;
        var total_b: u32 = 0;

        for (cells, 0..) |cell, i| {
            if (i == 4) continue;
            const n_cols = getU8ColorSlice(cell);
            total_r -= n_cols[1];
            total_g -= n_cols[2];
            total_b -= n_cols[3];

            // If neighbor is Red, it repels Red (-1) and attracts Blue (+1)
            if (n_cols[1] > n_cols[3]) {
                red_force -= 1;
                blue_force += 1;
            }
            // If neighbor is Blue, it repels Blue (-1) and attracts Red (+1)
            else if (n_cols[3] > n_cols[1]) {
                red_force += 1;
                blue_force -= 1;
            }
        }

        main_cols[1] = @intCast(@max(0, @min(255, @as(i32, main_cols[1]) + red_force)));
        main_cols[3] = @intCast(@max(0, @min(255, @as(i32, main_cols[3]) + blue_force)));

        // 3. Green borrows attributes of the color that takes up the most cells near it
        if (main_cols[2] > 0) { // If there is green here
            if (total_r > total_b and total_r > total_g) {
                // Mimic Red intensity
                main_cols[2] = @intCast((@as(u32, main_cols[2]) + total_r / 8) / 2);
            } else if (total_b > total_r and total_b > total_g) {
                // Mimic Blue intensity
                main_cols[2] = @intCast((@as(u32, main_cols[2]) + total_b / 8) / 2);
            }
        }
    }

    const new_argb = (@as(u32, main_cols[0]) << 24) |
        (@as(u32, main_cols[1]) << 16) |
        (@as(u32, main_cols[2]) << 8) |
        @as(u32, main_cols[3]);

    display.setPixel(cell_x, cell_y, display.fromArgb(new_argb));
}

fn getU8ColorSlice(argb: u32) [4]u8 {
    const a: u8 = @truncate(argb >> 24);
    const r: u8 = @truncate(argb >> 16);
    const g: u8 = @truncate(argb >> 8);
    const b: u8 = @truncate(argb);
    return .{ a, r, g, b };
}

fn getSurounding(display: *const Display, cell_x: usize, cell_y: usize) [9]u32 {
    var neighbors = [_]u32{0} ** 9;
    var i: usize = 0;

    for (0..3) |x| {
        for (0..3) |y| {
            const display_x: ?usize = switch (x) {
                0 => if (cell_x == 0) null else cell_x - 1,
                1 => cell_x,
                else => if (cell_x < display.width - 1) cell_x + 1 else null,
            };

            const display_y: ?usize = switch (y) {
                0 => if (cell_y == 0) null else cell_y - 1,
                1 => cell_y,
                else => if (cell_y < display.height - 1) cell_y + 1 else null,
            };

            if (display_x) |dx| {
                if (display_y) |dy| {
                    if (x < display.width and y < display.height) {
                        const native = display.getPrevPixel(dx, dy);
                        neighbors[i] = display.nativeToArgb(native);
                    }
                }
            }
            i += 1;
        }
    }
    return neighbors;
}
