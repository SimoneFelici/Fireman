const std = @import("std");
const dvui = @import("dvui");
const vm = @import("vm.zig");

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

pub fn appInit(win: *dvui.Window) !void {
    _ = win;
}

pub fn appDeinit(win: *dvui.Window) void {
    _ = win;
}

pub fn appFrame() !dvui.App.Result {
    var background = dvui.box(@src(), .{}, .{
        .expand = .both,
        .background = true,
        .style = .window,
    });
    defer background.deinit();

    dvui.label(@src(), "Fireman", .{}, .{});

    if (dvui.button(@src(), "Start", .{}, .{})) {
        startTestVm() catch |err| std.log.err("cannot start VM: {t}", .{err});
    }

    return .ok;
}

fn startTestVm() !void {
    const init = dvui.App.main_init.?;

    var arena_state: std.heap.ArenaAllocator = .init(init.gpa);
    defer arena_state.deinit();
    const arena = arena_state.allocator();

    const vms_dir = try vm.openVmsDir(arena, init.io, init.environ_map);
    defer vms_dir.close(init.io);

    vm.create(arena, init.io, vms_dir, "kali", .{
        .name = "Kali linux x64",
        .os = .linux,
        .iso = "/home/blue/Downloads/kali-linux-2026.3-installer-amd64.iso",
    }, 64) catch |err| switch (err) {
        error.PathAlreadyExists => {},
        else => return err,
    };

    _ = try vm.start(arena, init.io, vms_dir, "kali");
}

test {
    _ = @import("VmConfig.zig");
    _ = @import("vm.zig");
}
