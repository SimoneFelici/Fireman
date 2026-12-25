const std = @import("std");

const VmConfig = @This();

version: u32 = 1,
name: []const u8,
os: Os,
cores: u32 = 4,
ram_mib: u32 = 4096,
disk_gib: u32 = 64,
iso: ?[]const u8 = null,
gpu_acceleration: bool = true,
network: Network = .nat,

pub const Os = enum { linux, windows };
pub const Network = enum { nat, off };

pub fn parse(arena: std.mem.Allocator, source: [:0]const u8) !VmConfig {
    var diagnostics: std.zon.parse.Diagnostics = undefined;
    return std.zon.parse.fromSlice(VmConfig, .{
        .gpa = arena,
        .arena = arena,
        .source = source,
        .diagnostics = &diagnostics,
    });
}

pub fn write(config: VmConfig, writer: *std.Io.Writer) !void {
    try std.zon.stringify.serialize(config, .{}, writer);
}

test "missing fields" {
    var arena_state: std.heap.ArenaAllocator = .init(std.testing.allocator);
    defer arena_state.deinit();

    const config = try parse(arena_state.allocator(),
        \\.{ .name = "Windows 11 x64", .os = .windows }
    );

    try std.testing.expectEqual(4, config.cores);
    try std.testing.expectEqual(Network.nat, config.network);
}
