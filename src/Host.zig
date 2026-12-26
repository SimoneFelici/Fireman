const std = @import("std");

const Host = @This();

cores: u32,
ram_gib: u32,

pub fn read() !Host {
    const ram = try std.process.totalSystemMemory();
    return .{
        .cores = @intCast(try std.Thread.getCpuCount()),
        .ram_gib = @intCast(ram / (1024 * 1024 * 1024)),
    };
}
