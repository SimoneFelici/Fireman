const std = @import("std");
const dvui = @import("dvui");
const Vm = @import("Vm.zig");
const NewVm = @import("NewVm.zig");
const Host = @import("Host.zig");

var new_vm: NewVm = .{};
var host: Host = undefined;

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
    host = try Host.read();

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

    if (dvui.button(@src(), "New VM", .{}, .{ .style = .highlight })) new_vm = .{ .open = true };

    {
        var scroll = dvui.scrollArea(@src(), .{}, .{ .expand = .both });
        defer scroll.deinit();

        for (vms, 0..) |vm, i| {
            var row = dvui.box(@src(), .{ .dir = .horizontal }, .{
                .id_extra = i,
                .expand = .horizontal,
            });
            defer row.deinit();

            dvui.label(@src(), "{s}", .{vm.config.name}, .{ .gravity_y = 0.5 });

            if (dvui.button(@src(), "Start", .{}, .{ .gravity_x = 1.0 })) {
                startVm(vm) catch |err| dvui.dialog(@src(), .{}, .{
                    .id_extra = i,
                    .title = vm.config.name,
                    .message = switch (err) {
                        error.DiskNotFound => "The disk of this virtual machine is missing",
                        else => @errorName(err),
                    },
                });
            }
        }
    }

    if (new_vm.frame(vms_dir, host)) {
        const arena = dvui.App.main_init.?.arena.allocator();
        vms = Vm.list(arena, dvui.io, vms_dir) catch |err| {
            std.log.err("cannot read VM list: {t}", .{err});
            return .ok;
        };
    }

    return .ok;
}

fn startVm(vm: Vm) !void {
    _ = try vm.start(dvui.currentWindow().arena(), dvui.io, vms_dir);
}

test {
    _ = @import("VmConfig.zig");
}
