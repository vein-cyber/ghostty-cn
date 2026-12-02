const std = @import("std");
const builtin = @import("builtin");
const assert = @import("../quirks.zig").inlineAssert;
const Allocator = std.mem.Allocator;
const ArenaAllocator = std.heap.ArenaAllocator;
const file_load = @import("file_load.zig");
const global = @import("../global.zig");
const log = std.log.scoped(.config);

/// The path to the configuration that should be opened for editing.
///
/// On Linux, this will use the file at the XDG config path. This is the
/// only valid path for Linux so we don't need to check for other paths.
///
/// On macOS, both XDG and AppSupport paths are valid. Because Ghostty
/// prioritizes AppSupport over XDG, we will use AppSupport if it exists,
/// followed by XDG if it exists, and finally AppSupport if neither exist.
/// For the existence check, we also prefer non-empty files over empty
/// files.
///
/// The returned value is allocated using the provided allocator.
pub fn openPath(alloc_gpa: Allocator) ![:0]const u8 {
    // Use an arena to make memory management easier in here.
    var arena = ArenaAllocator.init(alloc_gpa);
    defer arena.deinit();
    const alloc_arena = arena.allocator();

    if (comptime builtin.os.tag == .macos) file_load.migrateMacOSConfig(alloc_gpa);

    // Get the path we should open
    const config_path = try configPath(alloc_arena);

    if (!config_path.exists) {
        if (std.fs.path.dirname(config_path.name)) |config_dir| check_dir: {
            // Check to see if dir exists.
            const dir = std.Io.Dir.cwd().openDir(global.io(), config_dir, .{ .follow_symlinks = true }) catch |err| {
                switch (err) {
                    error.FileNotFound => {
                        // Create config directory recursively. Note that this does not
                        // allow intermediate symlinks by design, see
                        // std.Io.Threaded.dirCreateDirPath for why. If some sort of
                        // complex symlink structure is needed, it will need to be created
                        // manually.
                        try std.Io.Dir.cwd().createDirPath(global.io(), config_dir);
                        break :check_dir;
                    },
                    else => return err,
                }
            };
            dir.close(global.io());
        }

        // Try to create file and go on if it already exists
        if (std.Io.Dir.createFileAbsolute(
            global.io(),
            config_path.name,
            .{ .exclusive = true },
        )) |file| {
            file.close(global.io());
        } else |err| switch (err) {
            error.PathAlreadyExists => {},
            else => return err,
        }
    }

    return try alloc_gpa.dupeSentinel(u8, config_path.name, 0);
}

const ConfigPathResult = struct {
    name: []const u8,
    exists: bool,
};

/// Returns the config path to use for open for the current OS.
///
/// The allocator must be an arena allocator. No memory is freed by this
/// function and the resulting path is not all the memory that is allocated.
fn configPath(alloc_arena: Allocator) !ConfigPathResult {
    const paths: []const []const u8 = try configPathCandidates(alloc_arena);
    assert(paths.len > 0);

    // Find the first path that exists and is non-empty. If no paths are
    // non-empty but at least one exists, we will return the first path that
    // exists.
    var exists: ?[]const u8 = null;
    for (paths) |path| {
        const f = std.Io.Dir.openFileAbsolute(global.io(), path, .{}) catch |err| {
            switch (err) {
                // File doesn't exist, continue.
                error.BadPathName, error.FileNotFound => continue,

                else => {
                    if (comptime builtin.os.tag != .macos) return err;
                    log.warn("could not open configuration for editing at {s}: {}", .{ path, err });
                    continue;
                },
            }
        };
        defer f.close(global.io());

        // We expect stat to succeed because we just opened the file.
        const stat = f.stat(global.io()) catch |err| {
            if (comptime builtin.os.tag != .macos) return err;
            log.warn("could not inspect configuration for editing at {s}: {}", .{ path, err });
            continue;
        };
        if (comptime builtin.os.tag == .macos) {
            if (stat.kind != .file) continue;
        }

        // If the file is non-empty, return it.
        if (stat.size > 0) return .{
            .name = path,
            .exists = true,
        };

        // If the file is empty, remember it exists.
        if (exists == null) exists = path;
    }

    // No paths are non-empty, return the first path that exists.
    if (exists) |v| return .{
        .name = v,
        .exists = true,
    };

    // No paths are non-empty or exist, return the first path.
    return .{
        .name = paths[0],
        .exists = false,
    };
}

/// Returns a const list of possible paths the main config file could be
/// in for the current OS.
fn configPathCandidates(alloc_arena: Allocator) ![]const []const u8 {
    var paths: std.ArrayList([]const u8) = try .initCapacity(alloc_arena, 4);
    errdefer paths.deinit(alloc_arena);

    if (comptime builtin.target.os.tag == .macos) {
        for ([_]*const fn (Allocator) anyerror![]const u8{
            &file_load.defaultAppSupportPath, &file_load.legacyDefaultAppSupportPath,
            &file_load.defaultXdgPath,        &file_load.legacyDefaultXdgPath,
        }) |getPath| {
            paths.appendAssumeCapacity(getPath(alloc_arena) catch |err| {
                log.warn("could not resolve a PaneJet configuration path for editing: {}", .{err});
                continue;
            });
        }
        if (paths.items.len == 0) return error.ConfigPathUnavailable;
        return paths.items;
    }

    paths.appendAssumeCapacity(try file_load.defaultXdgPath(alloc_arena));
    paths.appendAssumeCapacity(try file_load.legacyDefaultXdgPath(alloc_arena));

    return paths.items;
}
