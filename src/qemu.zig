const std = @import("std");
const VmConfig = @import("VmConfig.zig");

/// QEMU command line
pub fn args(arena: std.mem.Allocator, config: VmConfig) ![]const []const u8 {
    var list: std.ArrayList([]const u8) = .empty;

    try list.appendSlice(arena, &.{
        "qemu-system-x86_64",
        "-accel",
        "kvm",
        "-machine",
        "q35,vmport=off",
        "-cpu",
        "host",
        "-smp",
        try std.fmt.allocPrint(arena, "sockets=1,cores={d},threads=1", .{config.cores}),
        "-m",
        try std.fmt.allocPrint(arena, "{d}M", .{config.ram_mib}),
        "-vga",
        "virtio",
        "-display",
        "gtk",
        "-device",
        "qemu-xhci",
        "-device",
        "usb-tablet",
        "-blockdev",
        "driver=qcow2,node-name=disk,discard=unmap,file.driver=file,file.filename=disk.qcow2",
        "-device",
        "virtio-blk-pci,drive=disk",
    });

    if (config.iso) |iso| {
        try list.appendSlice(arena, &.{ "-cdrom", iso });
    }

    switch (config.network) {
        .nat => try list.appendSlice(arena, &.{ "-nic", "user,model=virtio-net-pci" }),
        .off => try list.appendSlice(arena, &.{ "-nic", "none" }),
    }

    return list.items;
}
