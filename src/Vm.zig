const std = @import("std");
const VmConfig = @import("VmConfig.zig");
const qemu = @import("qemu.zig");

const Vm = @This();

folder: []const u8,
config: VmConfig,

pub fn create(
    arena: std.mem.Allocator,
    io: std.Io,
    vms_dir: std.Io.Dir,
    config: VmConfig,
    disk_gib: u32,
) !void {
    const name = config.name;
    if (name.len == 0 or std.mem.findScalar(u8, name, '/') != null) return error.InvalidName;

    try vms_dir.createDir(io, name, .default_dir);
    errdefer vms_dir.deleteTree(io, name) catch {};

    const vm_dir = try vms_dir.openDir(io, name, .{});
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
    return std.Io.Dir.cwd().createDirPathOpen(io, path, .{
        .open_options = .{ .iterate = true },
    });
}

/// XDG_DATA_HOME
/// ~/.local/share when it is not set
fn dataPath(arena: std.mem.Allocator, environ: *const std.process.Environ.Map) ![]const u8 {
    if (environ.get("XDG_DATA_HOME")) |path| {
        if (std.fs.path.isAbsolute(path)) return path;
    }
    const home = environ.get("HOME") orelse return error.HomeNotSet;
    return std.fs.path.join(arena, &.{ home, ".local/share" });
}

pub fn start(vm: Vm, arena: std.mem.Allocator, io: std.Io, vms_dir: std.Io.Dir) !std.process.Child {
    const vm_dir = try vms_dir.openDir(io, vm.folder, .{});
    defer vm_dir.close(io);

    vm_dir.access(io, "disk.qcow2", .{}) catch return error.DiskNotFound;

    const log = try vm_dir.createFile(io, "qemu.log", .{});
    defer log.close(io);

    return std.process.spawn(io, .{
        .argv = try qemu.args(arena, vm.config),
        .cwd = .{ .dir = vm_dir },
        .stdin = .ignore,
        .stdout = .{ .file = log },
        .stderr = .{ .file = log },
    });
}

/// Lists folders with a config.zon
pub fn list(arena: std.mem.Allocator, io: std.Io, vms_dir: std.Io.Dir) ![]const Vm {
    var vms: std.ArrayList(Vm) = .empty;

    var iterator = vms_dir.iterate();
    while (try iterator.next(io)) |item| {
        if (item.kind != .directory) continue;

        const vm_dir = vms_dir.openDir(io, item.name, .{}) catch continue;
        defer vm_dir.close(io);

        const config = VmConfig.load(arena, io, vm_dir) catch |err| {
            if (err != error.FileNotFound) {
                std.log.warn("skipping {s}: {t}", .{ item.name, err });
            }
            continue;
        };
        try vms.append(arena, .{
            .folder = try arena.dupe(u8, item.name),
            .config = config,
        });
    }

    return vms.items;
}
