const std = @import("std");
const dvui = @import("dvui");
const Vm = @import("Vm.zig");
const Host = @import("Host.zig");

const NewVm = @This();

open: bool = false,
cores: f32 = 4,
ram_gib: f32 = 4,
disk_gib: f32 = 64,

pub fn frame(self: *NewVm, vms_dir: std.Io.Dir, host: Host) bool {
    if (!self.open) return false;

    var window = dvui.floatingWindow(@src(), .{ .modal = true }, .{
        .min_size_content = .{ .w = 420 },
    });
    defer window.deinit();

    window.dragAreaSet(dvui.windowHeader(.{
        .title = "Create a new virtual machine",
        .open_flag = &self.open,
    }));

    var name_entry = dvui.textEntry(@src(), .{
        .text = .{ .internal = .{ .limit = 64 } },
        .placeholder = "Name",
    }, .{ .expand = .horizontal });
    const name = name_entry.textGet();
    const enter = name_entry.enter_pressed;
    name_entry.deinit();

    _ = dvui.sliderEntry(@src(), "CPU cores: {d:0.0}", .{
        .value = &self.cores,
        .min = 1,
        .max = @floatFromInt(host.cores),
        .interval = 1,
    }, .{ .expand = .horizontal });

    _ = dvui.sliderEntry(@src(), "Memory: {d:0.0} GiB", .{
        .value = &self.ram_gib,
        .min = 1,
        .max = @floatFromInt(host.ram_gib),
        .interval = 1,
    }, .{ .expand = .horizontal });

    _ = dvui.sliderEntry(@src(), "Disk: {d:0.0} GiB", .{
        .value = &self.disk_gib,
        .min = 1,
        .max = 2048,
        .interval = 1,
    }, .{ .expand = .horizontal });

    const clicked = dvui.button(@src(), "Create", .{}, .{ .style = .highlight, .gravity_x = 1.0 });
    if (!clicked and !enter) return false;

    self.create(name, vms_dir) catch |err| {
        dvui.toast(@src(), .{
            .subwindow_id = window.data().id,
            .message = switch (err) {
                error.PathAlreadyExists => "A virtual machine with this name already exists",
                error.InvalidName => "The name cannot be empty or contain /",
                else => @errorName(err),
            },
        });
        return false;
    };

    self.open = false;
    return true;
}

fn create(self: *NewVm, name: []const u8, vms_dir: std.Io.Dir) !void {
    const ram_gib: u32 = @round(self.ram_gib);
    try Vm.create(dvui.currentWindow().arena(), dvui.io, vms_dir, .{
        .name = std.mem.trim(u8, name, &std.ascii.whitespace),
        .os = .linux,
        .cores = @round(self.cores),
        .ram_mib = ram_gib * 1024,
    }, @round(self.disk_gib));
}
