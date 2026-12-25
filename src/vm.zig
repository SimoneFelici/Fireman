const std = @import("std");
const VmConfig = @import("VmConfig.zig");
const qemu = @import("qemu.zig");

pub fn create(
    arena: std.mem.Allocator,
    io: std.Io,
    vms_dir: std.Io.Dir,
    folder: []const u8,
    config: VmConfig,
    disk_gib: u32,
) !void {
    try vms_dir.createDir(io, folder, .default_dir);
    errdefer vms_dir.deleteTree(io, folder) catch {};

    const vm_dir = try vms_dir.openDir(io, folder, .{});
    defer vm_dir.close(io);

    try qemu.createDisk(arena, io, vm_dir, disk_gib);
    try config.save(io, vm_dir);
}

pub fn openVmsDir(
    arena: std.mem.Allocator,
    io: std.Io,
    environ: *const std.process.Environ.Map,
) !std.Io.Dir {
    const path = try std.fs.path.join(arena, &.{ try dataPath(arena, environ), "fireman" });
    return std.Io.Dir.cwd().createDirPathOpen(io, path, .{});
}

/// XDG_DATA_HOME
/// ~/.local/share when it is not set.
fn dataPath(arena: std.mem.Allocator, environ: *const std.process.Environ.Map) ![]const u8 {
    if (environ.get("XDG_DATA_HOME")) |path| {
        if (std.fs.path.isAbsolute(path)) return path;
    }
    const home = environ.get("HOME") orelse return error.HomeNotSet;
    return std.fs.path.join(arena, &.{ home, ".local/share" });
}

pub fn start(arena: std.mem.Allocator, io: std.Io, vms_dir: std.Io.Dir, folder: []const u8) !std.process.Child {
    const vm_dir = try vms_dir.openDir(io, folder, .{});
    defer vm_dir.close(io);

    const config = try VmConfig.load(arena, io, vm_dir);
    return std.process.spawn(io, .{
        .argv = try qemu.args(arena, config),
        .cwd = .{ .dir = vm_dir },
        .stdin = .ignore,
    });
}
