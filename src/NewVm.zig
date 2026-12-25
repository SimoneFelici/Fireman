const std = @import("std");
const dvui = @import("dvui");
const Vm = @import("Vm.zig");

const NewVm = @This();

open: bool = false,
name: [64]u8 = @splat(0),
error_message: ?[]const u8 = null,

pub fn frame(self: *NewVm, io: std.Io, vms_dir: std.Io.Dir) bool {
    if (!self.open) return false;

    var window = dvui.floatingWindow(@src(), .{ .modal = true }, .{
        .min_size_content = .{ .w = 420, .h = 200 },
    });
    defer window.deinit();

    window.dragAreaSet(dvui.windowHeader(.{
        .title = "Create a new virtual machine",
        .open_flag = &self.open,
    }));

    dvui.label(@src(), "Name", .{}, .{});
    var name = dvui.textEntry(@src(), .{ .text = .{ .buffer = &self.name } }, .{ .expand = .horizontal });
    name.deinit();

    if (self.error_message) |text| {
        dvui.labelNoFmt(@src(), text, .{}, .{
            .color_text = .{ .color = dvui.themeGet().color(.err, .border) },
        });
    }

    if (dvui.button(@src(), "Create", .{}, .{ .gravity_x = 1.0, .gravity_y = 1.0 })) {
        if (self.create(io, vms_dir)) {
            self.open = false;
            return true;
        } else |err| {
            self.error_message = switch (err) {
                error.PathAlreadyExists => "A virtual machine with this name already exists",
                error.InvalidName => "The name cannot be empty or contain /",
                else => @errorName(err),
            };
        }
    }
    return false;
}

fn create(self: *NewVm, io: std.Io, vms_dir: std.Io.Dir) !void {
    try Vm.create(dvui.currentWindow().arena(), io, vms_dir, .{
        .name = std.mem.trim(u8, std.mem.sliceTo(&self.name, 0), " "),
        .os = .linux,
    }, 64);
}
