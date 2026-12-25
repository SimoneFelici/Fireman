const std = @import("std");
const dvui = @import("dvui");
const Vm = @import("Vm.zig");
const NewVm = @import("NewVm.zig");

var new_vm: NewVm = .{};

pub const dvui_app: dvui.App = .{
    .config = .{ .startFn = startOptions },
    .frameFn = appFrame,
    .initFn = appInit,
    .deinitFn = appDeinit,
};

fn startOptions() dvui.App.StartOptions {
    _ = dvui.backend.c.SDL_SetAppMetadata(
        "Fireman",
        "0.1.0",
        "industries.eternalblue.Fireman",
    );

    return .{
        .size = .{ .w = 800.0, .h = 600.0 },
        .title = "Fireman",
        .app = "Fireman",
        .org = "industries.eternalblue",
        .window_init_options = .{ .keybinds_zoom = true },
    };
}

pub const main = dvui.App.main;
pub const panic = dvui.App.panic;

pub const std_options: std.Options = .{
    .logFn = dvui.App.logFn,
};

var vms_dir: std.Io.Dir = undefined;
var vms: []const Vm = &.{};

pub fn appInit(win: *dvui.Window) !void {
    _ = win;
    const init = dvui.App.main_init.?;
    const arena = init.arena.allocator();

    vms_dir = try Vm.openVmsDir(arena, init.io, init.environ_map);
    vms = try Vm.list(arena, init.io, vms_dir);

    // https://github.com/david-vanderson/dvui/issues/717
    dvui.ButtonWidget.defaults.padding = .{ .x = 6, .y = 7, .w = 6, .h = 5 };
}

pub fn appDeinit(win: *dvui.Window) void {
    _ = win;
    vms_dir.close(dvui.App.main_init.?.io);
}

pub fn appFrame() !dvui.App.Result {
    var background = dvui.box(@src(), .{}, .{
        .expand = .both,
        .background = true,
        .style = .window,
    });
    defer background.deinit();

    if (dvui.button(@src(), "New VM", .{}, .{})) new_vm = .{ .open = true };

    for (vms, 0..) |vm, i| {
        var row = dvui.box(@src(), .{ .dir = .horizontal }, .{
            .id_extra = i,
            .expand = .horizontal,
        });
        defer row.deinit();

        dvui.label(@src(), "{s}", .{vm.config.name}, .{ .gravity_y = 0.5 });

        if (dvui.button(@src(), "Start", .{}, .{ .gravity_x = 1.0 })) {
            startVm(vm) catch |err| {
                std.log.err("cannot start {s}: {t}", .{ vm.folder, err });
            };
        }
    }
    const init = dvui.App.main_init.?;
    if (new_vm.frame(init.io, vms_dir)) {
        if (Vm.list(init.arena.allocator(), init.io, vms_dir)) |new_list| {
            vms = new_list;
        } else |err| {
            std.log.err("cannot read VM list: {t}", .{err});
        }
    }

    return .ok;
}

fn startVm(vm: Vm) !void {
    const io = dvui.App.main_init.?.io;
    _ = try vm.start(dvui.currentWindow().arena(), io, vms_dir);
}

test {
    _ = @import("VmConfig.zig");
}
