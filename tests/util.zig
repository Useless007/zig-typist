const std = @import("std");

pub const TempConfigRoot = struct {
    allocator: std.mem.Allocator,
    tmp: std.testing.TmpDir,
    config_dir: []const u8,

    pub fn create(allocator: std.mem.Allocator) !TempConfigRoot {
        var tmp = std.testing.tmpDir(.{});
        const config_rel = "zig-typist-config";
        try tmp.dir.makePath(config_rel);
        const config_dir = try tmp.dir.realpathAlloc(allocator, config_rel);
        return .{ .allocator = allocator, .tmp = tmp, .config_dir = config_dir };
    }

    pub fn dir(self: *TempConfigRoot) *std.fs.Dir {
        return &self.tmp.dir;
    }

    pub fn path(self: *const TempConfigRoot) []const u8 {
        return self.config_dir;
    }

    pub fn cleanup(self: *TempConfigRoot) void {
        self.allocator.free(self.config_dir);
        self.tmp.cleanup();
    }
};

pub fn assertValidUtf8(text: []const u8) !void {
    _ = try std.unicode.Utf8View.init(text);
}
