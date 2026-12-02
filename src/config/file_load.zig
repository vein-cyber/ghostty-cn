const std = @import("std");
const builtin = @import("builtin");
const assert = @import("../quirks.zig").inlineAssert;
const Allocator = std.mem.Allocator;
const build_config = @import("../build_config.zig");
const internal_os = @import("../os/main.zig");
const global = @import("../global.zig");

const log = std.log.scoped(.config);
pub const xdg_config_dir = if (builtin.os.tag == .macos) "panejet" else "ghostty";
const macos_config_name = "config.panejet";
const config_name = if (builtin.os.tag == .macos) macos_config_name else "config.ghostty";
const app_support_dir = "com.vein-cyber.panejet";

/// Default path for the XDG home configuration file. Returned value
/// must be freed by the caller.
pub fn defaultXdgPath(alloc: Allocator) ![]const u8 {
    return xdgPath(alloc, xdg_config_dir ++ "/" ++ config_name);
}

/// Ghostty <1.3.0 default path for the XDG home configuration file.
/// Returned value must be freed by the caller.
pub fn legacyDefaultXdgPath(alloc: Allocator) ![]const u8 {
    return xdgPath(alloc, xdg_config_dir ++ "/config");
}

pub fn xdgPath(alloc: Allocator, subdir: []const u8) ![]const u8 {
    var environ_map = try global.environMap();
    defer environ_map.deinit();
    if (comptime builtin.os.tag == .macos) {
        if (environ_map.get("XDG_CONFIG_HOME")) |path| {
            if (!std.fs.path.isAbsolute(path)) _ = environ_map.orderedRemove("XDG_CONFIG_HOME");
        }
    }
    return try internal_os.xdg.config(
        global.io(),
        alloc,
        &environ_map,
        .{ .subdir = subdir },
    );
}

/// Preferred default path for the XDG home configuration file.
/// Returned value must be freed by the caller.
pub fn preferredXdgPath(alloc: Allocator) ![]const u8 {
    // If the XDG path exists, use that.
    const xdg_path = try defaultXdgPath(alloc);
    if (open(global.io(), xdg_path)) |f| {
        f.close(global.io());
        return xdg_path;
    } else |_| {}

    // Try the legacy path
    errdefer alloc.free(xdg_path);
    const legacy_xdg_path = try legacyDefaultXdgPath(alloc);
    if (open(global.io(), legacy_xdg_path)) |f| {
        f.close(global.io());
        alloc.free(xdg_path);
        return legacy_xdg_path;
    } else |_| {}

    // Legacy path and XDG path both don't exist. Return the
    // new one.
    alloc.free(legacy_xdg_path);
    return xdg_path;
}

/// Default path for the macOS Application Support configuration file.
/// Returned value must be freed by the caller.
pub fn defaultAppSupportPath(alloc: Allocator) ![]const u8 {
    return try internal_os.macos.appSupportDir(alloc, app_support_dir, macos_config_name);
}

/// Ghostty <1.3.0 default path for the macOS Application Support
/// configuration file. Returned value must be freed by the caller.
pub fn legacyDefaultAppSupportPath(alloc: Allocator) ![]const u8 {
    return try internal_os.macos.appSupportDir(alloc, app_support_dir, "config");
}

/// Preferred default path for the macOS Application Support configuration file.
/// Returned value must be freed by the caller.
pub fn preferredAppSupportPath(alloc: Allocator) ![]const u8 {
    // If the app support path exists, use that.
    const app_support_path = try defaultAppSupportPath(alloc);
    if (open(global.io(), app_support_path)) |f| {
        f.close(global.io());
        return app_support_path;
    } else |_| {}

    // Try the legacy path
    errdefer alloc.free(app_support_path);
    const legacy_app_support_path = try legacyDefaultAppSupportPath(alloc);
    if (open(global.io(), legacy_app_support_path)) |f| {
        f.close(global.io());
        alloc.free(app_support_path);
        return legacy_app_support_path;
    } else |_| {}

    // Legacy path and app support path both don't exist. Return the
    // new one.
    alloc.free(legacy_app_support_path);
    return app_support_path;
}

/// Returns the path to the preferred default configuration file.
/// This is the file where users should place their configuration.
///
/// This doesn't create or populate the file with any default
/// contents; downstream callers must handle this.
///
/// The returned value must be freed by the caller.
pub fn preferredDefaultFilePath(alloc: Allocator) ![]const u8 {
    switch (builtin.target.os.tag) {
        .macos => {
            migrateMacOSConfig(alloc);

            // macOS prefers the Application Support directory
            // if it exists.
            const app_support_path = preferredAppSupportPath(alloc) catch |err| {
                log.warn("could not resolve the Application Support configuration path: {}", .{err});
                return preferredXdgPath(alloc);
            };
            const app_support_file = open(global.io(), app_support_path) catch {
                // Try the XDG path if it exists
                const xdg_path = preferredXdgPath(alloc) catch |err| {
                    log.warn("could not resolve the XDG configuration path: {}", .{err});
                    return app_support_path;
                };
                const xdg_file = open(global.io(), xdg_path) catch {
                    // If neither file exists, use app support
                    alloc.free(xdg_path);
                    return app_support_path;
                };
                xdg_file.close(global.io());
                alloc.free(app_support_path);
                return xdg_path;
            };
            app_support_file.close(global.io());
            return app_support_path;
        },

        // All other platforms use XDG only
        else => return try preferredXdgPath(alloc),
    }
}

/// Import each old configuration tree once. Keeping both trees preserves
/// lookup order and relative paths within each directory.
pub fn migrateMacOSConfig(alloc: Allocator) void {
    for (macos_trees) |tree| {
        const directory = tree.readDirectory(alloc) catch |err| {
            log.warn("could not resolve the {t} configuration directory: {}", .{ tree, err });
            continue;
        };
        alloc.free(directory);
    }
}

// The Application Support tree is loaded last, so its settings take precedence.
pub const macos_trees = [_]MacOSConfigTree{ .xdg, .app_support };

pub const MacOSConfigTree = enum {
    xdg,
    app_support,

    /// Resolve the tree for reading. The returned path may be a legacy path
    /// and must never be used as a destination for the editor.
    pub fn readDirectory(self: MacOSConfigTree, alloc: Allocator) ![]const u8 {
        const target = switch (self) {
            .xdg => try xdgPath(alloc, xdg_config_dir),
            .app_support => try internal_os.macos.appSupportDir(alloc, app_support_dir, ""),
        };
        defer alloc.free(target);
        const legacy_name = switch (self) {
            .xdg => "ghostty",
            .app_support => build_config.bundle_id,
        };
        return resolveReadDirectory(global.io(), alloc, target, legacy_name);
    }
};

fn resolveReadDirectory(io: std.Io, alloc: Allocator, target: []const u8, legacy_name: []const u8) ![]const u8 {
    migrateConfigDirectory(io, alloc, target, legacy_name) catch |err| {
        log.warn("could not migrate config directory {s}: {}", .{ target, err });
        // An existing PaneJet tree stays authoritative, even if it is empty
        // or its files could not be renamed. Only use the old tree when we
        // can establish that the new directory does not exist.
        if (std.Io.Dir.cwd().statFile(io, target, .{ .follow_symlinks = false })) |_| {} else |stat_err| switch (stat_err) {
            error.FileNotFound => return std.fs.path.join(alloc, &.{ std.fs.path.dirname(target).?, legacy_name }),
            else => {},
        }
    };
    return alloc.dupe(u8, target);
}

/// A legacy config filename is readable if the primary file is absent.
pub fn macOSReadPrimaryPath(alloc: Allocator, directory: []const u8) ![]const u8 {
    const path = try std.fs.path.join(alloc, &.{ directory, macos_config_name });
    errdefer alloc.free(path);
    if (std.Io.Dir.cwd().statFile(global.io(), path, .{ .follow_symlinks = false })) |_| {} else |err| switch (err) {
        error.FileNotFound => {
            const legacy = try std.fs.path.join(alloc, &.{ directory, "config.ghostty" });
            alloc.free(path);
            return legacy;
        },
        else => {},
    }
    return path;
}

fn migrateConfigDirectory(io: std.Io, alloc: Allocator, path: []const u8, old_name: []const u8) !void {
    const parent_path = std.fs.path.dirname(path) orelse return error.BadPathName;
    const name = std.fs.path.basename(path);
    const cwd = std.Io.Dir.cwd();
    const parent = cwd.openDir(io, parent_path, .{}) catch |err| switch (err) {
        error.FileNotFound => try cwd.createDirPathOpen(io, parent_path, .{}),
        else => return err,
    };
    defer parent.close(io);

    // An existing PaneJet directory also records that migration is complete.
    if (parent.statFile(io, name, .{ .follow_symlinks = false })) |_| {
        const target = try parent.openDir(io, name, .{});
        defer target.close(io);
        return promoteConfigName(io, target);
    } else |err| switch (err) {
        error.FileNotFound => {},
        else => return err,
    }

    var random: [16]u8 = undefined;
    io.random(&random);
    var buffer: [64]u8 = undefined;
    const temporary = std.fmt.bufPrint(&buffer, ".panejet-import-{s}", .{std.fmt.bytesToHex(random, .lower)}) catch unreachable;
    try parent.createDir(io, temporary, .fromMode(0o700));
    defer parent.deleteTree(io, temporary) catch {};
    const target = try parent.openDir(io, temporary, .{});
    defer target.close(io);

    if (parent.openDir(io, old_name, .{ .iterate = true })) |source| {
        defer source.close(io);
        var walker = try source.walk(alloc);
        defer walker.deinit();
        while (try walker.next(io)) |entry| {
            switch (entry.kind) {
                .directory => try target.createDir(io, entry.path, .default_dir),
                .file => try source.copyFile(entry.path, target, entry.path, io, .{}),
                .sym_link => {
                    // Import linked files by value without traversing linked directories.
                    const stat = source.statFile(io, entry.path, .{}) catch |err| switch (err) {
                        error.FileNotFound, error.SymLinkLoop => continue,
                        else => return err,
                    };
                    if (stat.kind == .file) try source.copyFile(entry.path, target, entry.path, io, .{});
                },
                else => {},
            }
        }
    } else |err| switch (err) {
        error.FileNotFound => {},
        else => return err,
    }

    try promoteConfigName(io, target);

    // Publish atomically without replacing any directory created meanwhile.
    parent.renamePreserve(temporary, parent, name, io) catch |err| switch (err) {
        error.PathAlreadyExists => {},
        else => return err,
    };
}

/// The primary file wins over the older extensionless file when both exist.
fn promoteConfigName(io: std.Io, dir: std.Io.Dir) !void {
    for ([_][]const u8{ "config.ghostty", "config" }, 0..) |old_name, i| {
        dir.renamePreserve(old_name, dir, macos_config_name, io) catch |err| switch (err) {
            error.FileNotFound => continue,
            error.PathAlreadyExists => return,
            else => return err,
        };
        const old_backups = [_][]const u8{ "config.ghostty.ghostty-cn-backups", "config.ghostty-cn-backups" };
        dir.renamePreserve(old_backups[i], dir, macos_config_name ++ ".ghostty-cn-backups", io) catch |err| switch (err) {
            error.FileNotFound, error.PathAlreadyExists => {},
            else => log.warn("error renaming the configuration backup directory: {}", .{err}),
        };
        return;
    }
}

test "PaneJet imports a separate configuration tree once" {
    if (builtin.os.tag != .macos) return error.SkipZigTest;
    const testing = std.testing;
    const io = testing.io;
    var arena = std.heap.ArenaAllocator.init(testing.allocator);
    defer arena.deinit();
    const alloc = arena.allocator();
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    const directory = try tmp.dir.realPathFileAlloc(io, ".", alloc);
    const panejet = try std.fs.path.join(alloc, &.{ directory, "panejet" });
    try tmp.dir.createDirPath(io, "ghostty/themes");
    try tmp.dir.writeFile(io, .{ .sub_path = "shared", .data = "font-size = 13\n" });
    try tmp.dir.symLink(io, "../shared", "ghostty/config.ghostty", .{});
    try tmp.dir.writeFile(io, .{ .sub_path = "ghostty/themes/Custom", .data = "foreground = white\n" });
    try tmp.dir.createDirPath(io, "ghostty/config.ghostty.ghostty-cn-backups");

    try migrateConfigDirectory(io, alloc, panejet, "ghostty");
    const copied = try tmp.dir.statFile(io, "panejet/config.panejet", .{ .follow_symlinks = false });
    try testing.expectEqual(.file, copied.kind);
    try testing.expectEqualStrings("font-size = 13\n", try tmp.dir.readFileAlloc(io, "panejet/config.panejet", alloc, .unlimited));
    try testing.expectEqualStrings("foreground = white\n", try tmp.dir.readFileAlloc(io, "panejet/themes/Custom", alloc, .unlimited));
    try testing.expectEqual(.directory, (try tmp.dir.statFile(io, "panejet/config.panejet.ghostty-cn-backups", .{})).kind);

    try tmp.dir.writeFile(io, .{ .sub_path = "shared", .data = "font-size = 20\n" });
    try tmp.dir.writeFile(io, .{ .sub_path = "panejet/config.panejet", .data = "font-size = 15\n" });
    try migrateConfigDirectory(io, alloc, panejet, "ghostty");
    try testing.expectEqualStrings("font-size = 15\n", try tmp.dir.readFileAlloc(io, "panejet/config.panejet", alloc, .unlimited));
    try testing.expectEqualStrings("font-size = 20\n", try tmp.dir.readFileAlloc(io, "ghostty/config.ghostty", alloc, .unlimited));
    try tmp.dir.deleteFile(io, "panejet/config.panejet");
    try migrateConfigDirectory(io, alloc, panejet, "ghostty");
    try testing.expectError(error.FileNotFound, tmp.dir.statFile(io, "panejet/config.panejet", .{}));

    try tmp.dir.writeFile(io, .{ .sub_path = "panejet/config", .data = "font-size = 19\n" });
    try migrateConfigDirectory(io, alloc, panejet, "ghostty");
    try testing.expectEqualStrings("font-size = 19\n", try tmp.dir.readFileAlloc(io, "panejet/config.panejet", alloc, .unlimited));
}

test "PaneJet reads the old tree only while an isolated directory cannot be created" {
    if (builtin.os.tag != .macos) return error.SkipZigTest;
    const testing = std.testing;
    const io = testing.io;
    var arena = std.heap.ArenaAllocator.init(testing.allocator);
    defer arena.deinit();
    const alloc = arena.allocator();
    var tmp = testing.tmpDir(.{});
    defer tmp.cleanup();
    const directory = try tmp.dir.realPathFileAlloc(io, ".", alloc);
    const xdg = try std.fs.path.join(alloc, &.{ directory, "xdg/panejet" });
    const xdg_legacy = try std.fs.path.join(alloc, &.{ directory, "xdg/ghostty" });
    const support = try std.fs.path.join(alloc, &.{ directory, "support/panejet" });
    try tmp.dir.createDirPath(io, "xdg/ghostty");
    try tmp.dir.createDirPath(io, "support/ghostty");
    try tmp.dir.writeFile(io, .{ .sub_path = "xdg/ghostty/config.ghostty", .data = "font-size = 37\n" });
    try tmp.dir.writeFile(io, .{ .sub_path = "support/ghostty/config.ghostty", .data = "font-size = 39\n" });

    const parent = try tmp.dir.openDir(io, "xdg", .{});
    defer parent.close(io);
    try parent.setPermissions(io, .fromMode(0o555));
    defer parent.setPermissions(io, .fromMode(0o755)) catch {};

    try testing.expectEqualStrings(xdg_legacy, try resolveReadDirectory(io, alloc, xdg, "ghostty"));
    try testing.expectEqualStrings(support, try resolveReadDirectory(io, alloc, support, "ghostty"));
    try testing.expectEqualStrings("font-size = 39\n", try tmp.dir.readFileAlloc(io, "support/panejet/config.panejet", alloc, .unlimited));

    try parent.setPermissions(io, .fromMode(0o755));
    try parent.createDir(io, "panejet", .fromMode(0o755));
    const existing = try parent.openDir(io, "panejet", .{});
    defer existing.close(io);
    try existing.writeFile(io, .{ .sub_path = "config.ghostty", .data = "font-size = 41\n" });
    try existing.setPermissions(io, .fromMode(0o555));
    defer existing.setPermissions(io, .fromMode(0o755)) catch {};
    try testing.expectEqualStrings(xdg, try resolveReadDirectory(io, alloc, xdg, "ghostty"));
    try testing.expectError(error.FileNotFound, tmp.dir.statFile(io, "xdg/panejet/config.panejet", .{}));
    const readable = try macOSReadPrimaryPath(alloc, xdg);
    try testing.expectEqualStrings("font-size = 41\n", try std.Io.Dir.cwd().readFileAlloc(io, readable, alloc, .unlimited));
}

const OpenFileError = error{
    FileNotFound,
    FileIsEmpty,
    FileOpenFailed,
    NotAFile,
};

/// Opens the file at the given path and returns the file handle
/// if it exists and is non-empty. This also constrains the possible
/// errors to a smaller set that we can explicitly handle.
pub fn open(io: std.Io, path: []const u8) OpenFileError!std.Io.File {
    assert(std.fs.path.isAbsolute(path));

    var file = std.Io.Dir.openFileAbsolute(
        io,
        path,
        .{},
    ) catch |err| switch (err) {
        error.FileNotFound => return OpenFileError.FileNotFound,
        else => {
            log.warn("unexpected file open error path={s} err={}", .{
                path,
                err,
            });
            return OpenFileError.FileOpenFailed;
        },
    };
    errdefer file.close(io);

    const stat = file.stat(io) catch |err| {
        log.warn("error getting file stat path={s} err={}", .{
            path,
            err,
        });
        return OpenFileError.FileOpenFailed;
    };
    switch (stat.kind) {
        .file => {},
        else => return OpenFileError.NotAFile,
    }

    if (stat.size == 0) return OpenFileError.FileIsEmpty;

    return file;
}
