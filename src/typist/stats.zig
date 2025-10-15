const std = @import("std");
const mem = std.mem;
const fs = std.fs;
const builtin = @import("builtin");
const lessons = @import("lessons.zig");
const stats_logger = std.log.scoped(.stats);

pub const SessionEntry = struct {
    timestamp_iso: []const u8,
    lesson_slug: []const u8,
    lesson_display_name: []const u8,
    language: lessons.Language,
    gross_accuracy: f32,
    characters_per_minute: f32,
    duration_ms: u64,
};

pub const HistoryStore = struct {
    allocator: mem.Allocator,
    config_dir: []const u8,
    history_path: []const u8,

    pub fn init(allocator: mem.Allocator) !HistoryStore {
        const paths = try resolvePaths(allocator, null);
        return .{
            .allocator = allocator,
            .config_dir = paths.config_dir,
            .history_path = paths.history_file,
        };
    }

    pub fn initWithPaths(allocator: mem.Allocator, config_dir: []const u8, history_path: []const u8) HistoryStore {
        return .{
            .allocator = allocator,
            .config_dir = config_dir,
            .history_path = history_path,
        };
    }

    pub fn deinit(self: *HistoryStore) void {
        self.allocator.free(self.config_dir);
        self.allocator.free(self.history_path);
    }

    pub fn ensureReady(self: *HistoryStore) !void {
        var cwd = fs.cwd();
        cwd.makePath(self.config_dir) catch |err| {
            if (isReadOnlyError(err)) return StatsError.ReadOnlyHistory;
            return err;
        };
        if (builtin.os.tag != .windows) {
            // Directory permissions are left at system defaults.
        }
        var file = cwd.createFile(self.history_path, .{
            .truncate = false,
            .read = true,
            .exclusive = false,
            .mode = if (builtin.os.tag == .windows) fs.File.default_mode else 0o600,
        }) catch |err| {
            if (isReadOnlyError(err)) return StatsError.ReadOnlyHistory;
            return err;
        };
        defer file.close();
        if (builtin.os.tag != .windows) {
            file.chmod(0o600) catch |err| {
                if (isReadOnlyError(err)) return StatsError.ReadOnlyHistory;
                if (err == error.OperationNotSupported) return;
                if (err == error.UnsupportedFeature) return;
                return err;
            };
        }
    }

    pub fn appendEntry(self: *HistoryStore, entry: SessionEntry) !void {
        self.ensureReady() catch |err| {
            if (isReadOnlyError(err)) return StatsError.ReadOnlyHistory;
            return err;
        };

        var cwd = fs.cwd();
        var file = cwd.openFile(self.history_path, .{ .mode = .read_write }) catch |err| {
            if (isReadOnlyError(err)) return StatsError.ReadOnlyHistory;
            return err;
        };
        defer file.close();
        file.seekFromEnd(0) catch |err| {
            if (isReadOnlyError(err)) return StatsError.ReadOnlyHistory;
            return err;
        };
        var buffer = std.ArrayListUnmanaged(u8){};
        defer buffer.deinit(self.allocator);
        var writer = buffer.writer(self.allocator);
        try writer.writeAll("{\"timestamp_iso\":");
        try writeJsonString(&writer, entry.timestamp_iso);
        try writer.writeAll(",\"lesson_slug\":");
        try writeJsonString(&writer, entry.lesson_slug);
        try writer.writeAll(",\"lesson_display_name\":");
        try writeJsonString(&writer, entry.lesson_display_name);
        try writer.writeAll(",\"language\":");
        try writeJsonString(&writer, lessons.languageCode(entry.language));
        try std.fmt.format(writer, ",\"gross_accuracy\":{d:.4},\"characters_per_minute\":{d:.4},\"duration_ms\":{d}", .{
            entry.gross_accuracy,
            entry.characters_per_minute,
            entry.duration_ms,
        });
        try writer.writeByte('}');
        try writer.writeByte('\n');
        file.writeAll(buffer.items) catch |err| {
            if (isReadOnlyError(err)) return StatsError.ReadOnlyHistory;
            return err;
        };
        file.sync() catch |err| {
            if (isReadOnlyError(err)) return StatsError.ReadOnlyHistory;
            return err;
        };

        logLessonCompletion(entry);
    }
};

pub const ConfigPaths = struct {
    config_dir: []const u8,
    history_file: []const u8,
};

pub const StatsError = error{
    ReadOnlyHistory,
    CorruptedHistory,
};

pub const read_only_warning = "Warning: history directory is read-only; session was not saved.\n";

const SessionEntryJson = struct {
    timestamp_iso: []const u8,
    lesson_slug: []const u8,
    lesson_display_name: []const u8,
    language: []const u8,
    gross_accuracy: f64,
    characters_per_minute: f64,
    duration_ms: u64,
};

fn decodeLanguage(code: []const u8) !lessons.Language {
    if (std.ascii.eqlIgnoreCase(code, "en")) return .english;
    if (std.ascii.eqlIgnoreCase(code, "th")) return .thai;
    return StatsError.CorruptedHistory;
}

fn freeEntry(allocator: mem.Allocator, entry: SessionEntry) void {
    allocator.free(entry.timestamp_iso);
    allocator.free(entry.lesson_slug);
    allocator.free(entry.lesson_display_name);
}

pub fn resolvePaths(allocator: mem.Allocator, override_root: ?[]const u8) !ConfigPaths {
    if (override_root) |root_path| {
        const config_dir = try allocator.dupe(u8, root_path);
        errdefer allocator.free(config_dir);
        const history_file = try fs.path.join(allocator, &.{ config_dir, "history.jsonl" });
        return .{ .config_dir = config_dir, .history_file = history_file };
    }

    if (std.process.getEnvVarOwned(allocator, "ZIG_TYPist_CONFIG_DIR")) |custom| {
        errdefer allocator.free(custom);
        const history_file = try fs.path.join(allocator, &.{ custom, "history.jsonl" });
        return .{ .config_dir = custom, .history_file = history_file };
    } else |_| {}

    const base_dir = try determineBaseDir(allocator);
    const config_dir = try fs.path.join(allocator, &.{ base_dir, "zig-typist" });
    allocator.free(base_dir);
    errdefer allocator.free(config_dir);
    const history_file = try fs.path.join(allocator, &.{ config_dir, "history.jsonl" });
    return .{ .config_dir = config_dir, .history_file = history_file };
}

fn determineBaseDir(allocator: mem.Allocator) ![]const u8 {
    if (std.process.getEnvVarOwned(allocator, "XDG_DATA_HOME")) |xdg| {
        return xdg;
    } else |_| {}

    if (builtin.os.tag == .windows) {
        if (std.process.getEnvVarOwned(allocator, "LOCALAPPDATA")) |local| {
            return local;
        } else |_| {}
        if (std.process.getEnvVarOwned(allocator, "APPDATA")) |appdata| {
            return appdata;
        } else |_| {}
    }

    if (std.process.getEnvVarOwned(allocator, "HOME")) |home| {
        const joined = try fs.path.join(allocator, &.{ home, ".local", "share" });
        allocator.free(home);
        return joined;
    } else |_| {}

    return fs.cwd().realpathAlloc(allocator, ".");
}

pub const LoadError = error{};

fn writeJsonString(writer: anytype, value: []const u8) !void {
    try writer.writeByte('"');
    for (value) |byte| {
        switch (byte) {
            '"' => try writer.writeAll("\\\""),
            '\\' => try writer.writeAll("\\\\"),
            '\n' => try writer.writeAll("\\n"),
            '\r' => try writer.writeAll("\\r"),
            '\t' => try writer.writeAll("\\t"),
            else => try writer.writeByte(byte),
        }
    }
    try writer.writeByte('"');
}

pub const History = struct {
    allocator: mem.Allocator,
    entries: []SessionEntry,

    pub fn deinit(self: *History) void {
        for (self.entries) |entry| {
            self.allocator.free(entry.timestamp_iso);
            self.allocator.free(entry.lesson_slug);
            self.allocator.free(entry.lesson_display_name);
        }
        self.allocator.free(self.entries);
    }
};

pub const EntrySlice = struct {
    allocator: mem.Allocator,
    entries: []SessionEntry,

    pub fn deinit(self: *EntrySlice) void {
        self.allocator.free(self.entries);
    }
};

pub fn loadEntries(self: *HistoryStore, allocator: mem.Allocator) !History {
    var cwd = fs.cwd();
    var file = cwd.openFile(self.history_path, .{ .mode = .read_only }) catch |err| switch (err) {
        error.FileNotFound => {
            const empty = try allocator.alloc(SessionEntry, 0);
            return .{ .allocator = allocator, .entries = empty };
        },
        else => return err,
    };
    defer file.close();

    var entries = std.ArrayListUnmanaged(SessionEntry){};
    errdefer {
        for (entries.items) |item| {
            freeEntry(allocator, item);
        }
        entries.deinit(allocator);
    }

    const contents = try file.readToEndAlloc(allocator, 4 * 1024 * 1024);
    defer allocator.free(contents);

    var iter = std.mem.splitScalar(u8, contents, '\n');
    while (iter.next()) |line| {
        const trimmed = std.mem.trim(u8, line, " \r\n\t");
        if (trimmed.len == 0) continue;

        var parsed = std.json.parseFromSlice(SessionEntryJson, allocator, trimmed, .{}) catch |err| {
            if (err == error.OutOfMemory) return err;
            return StatsError.CorruptedHistory;
        };
        defer parsed.deinit();
        const raw = parsed.value;

        const timestamp = try allocator.dupe(u8, raw.timestamp_iso);
        const slug = try allocator.dupe(u8, raw.lesson_slug);
        const display = try allocator.dupe(u8, raw.lesson_display_name);

        const language = decodeLanguage(raw.language) catch |err| {
            allocator.free(display);
            allocator.free(slug);
            allocator.free(timestamp);
            return err;
        };

        const entry = SessionEntry{
            .timestamp_iso = timestamp,
            .lesson_slug = slug,
            .lesson_display_name = display,
            .language = language,
            .gross_accuracy = @floatCast(raw.gross_accuracy),
            .characters_per_minute = @floatCast(raw.characters_per_minute),
            .duration_ms = raw.duration_ms,
        };

        try entries.append(allocator, entry);
    }

    const owned = try entries.toOwnedSlice(allocator);
    return .{
        .allocator = allocator,
        .entries = owned,
    };
}

pub fn filterByLanguage(allocator: mem.Allocator, entries: []const SessionEntry, language: ?lessons.Language) !EntrySlice {
    if (language) |target| {
        var filtered = std.ArrayListUnmanaged(SessionEntry){};
        errdefer filtered.deinit(allocator);
        for (entries) |entry| {
            if (entry.language == target) {
                try filtered.append(allocator, entry);
            }
        }
        const owned = try filtered.toOwnedSlice(allocator);
        return .{ .allocator = allocator, .entries = owned };
    }

    const dup = try allocator.alloc(SessionEntry, entries.len);
    if (entries.len != 0) {
        mem.copyForwards(SessionEntry, dup, entries);
    }
    return .{ .allocator = allocator, .entries = dup };
}

pub const ResetResult = enum {
    performed,
    skipped,
};

pub fn reset(self: *HistoryStore, confirmed: bool) !ResetResult {
    if (!confirmed) {
        logHistoryReset(.skipped);
        return .skipped;
    }

    self.ensureReady() catch |err| {
        if (isReadOnlyError(err)) return StatsError.ReadOnlyHistory;
        return err;
    };

    var cwd = fs.cwd();
    var file = cwd.openFile(self.history_path, .{ .mode = .read_write }) catch |err| switch (err) {
        error.FileNotFound => {
            logHistoryReset(.performed);
            return .performed;
        },
        else => {
            if (isReadOnlyError(err)) return StatsError.ReadOnlyHistory;
            return err;
        },
    };
    defer file.close();

    file.setEndPos(0) catch |err| {
        if (isReadOnlyError(err)) return StatsError.ReadOnlyHistory;
        return err;
    };
    file.sync() catch |err| {
        if (isReadOnlyError(err)) return StatsError.ReadOnlyHistory;
        return err;
    };
    logHistoryReset(.performed);
    return .performed;
}

pub fn isReadOnlyError(err: anyerror) bool {
    return switch (err) {
        StatsError.ReadOnlyHistory => true,
        error.AccessDenied => true,
        error.PermissionDenied => true,
        error.ReadOnlyFilesystem => true,
        error.OperationNotPermitted => true,
        error.SharingViolation => true,
        else => false,
    };
}

fn logLessonCompletion(entry: SessionEntry) void {
    stats_logger.info(
        "{{\"event\":\"lesson_complete\",\"lesson\":\"{s}\",\"language\":\"{s}\",\"accuracy\":{d:.4},\"cpm\":{d:.2},\"duration_ms\":{d}}}",
        .{
            entry.lesson_slug,
            lessons.languageCode(entry.language),
            entry.gross_accuracy,
            entry.characters_per_minute,
            entry.duration_ms,
        },
    );
}

fn logHistoryReset(result: ResetResult) void {
    const status = switch (result) {
        .performed => "performed",
        .skipped => "skipped",
    };
    stats_logger.info(
        "{{\"event\":\"history_reset\",\"result\":\"{s}\"}}",
        .{status},
    );
}

test "history load filters by language" {
    const allocator = std.testing.allocator;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();

    try tmp.dir.makePath("zig-typist");
    const config_dir = try tmp.dir.realpathAlloc(allocator, "zig-typist");
    const history_path = try fs.path.join(allocator, &.{ config_dir, "history.jsonl" });

    var store = HistoryStore.initWithPaths(allocator, config_dir, history_path);
    defer store.deinit();
    try store.ensureReady();

    const base_entry = SessionEntry{
        .timestamp_iso = "2025-01-01T00:00:00Z",
        .lesson_slug = "slug-1",
        .lesson_display_name = "Lesson One",
        .language = lessons.Language.english,
        .gross_accuracy = 0.95,
        .characters_per_minute = 250,
        .duration_ms = 1200,
    };
    try store.appendEntry(base_entry);
    try store.appendEntry(.{
        .timestamp_iso = "2025-01-02T00:00:00Z",
        .lesson_slug = "slug-2",
        .lesson_display_name = "บทเรียนสอง",
        .language = lessons.Language.thai,
        .gross_accuracy = 0.85,
        .characters_per_minute = 200,
        .duration_ms = 1500,
    });

    var history = try loadEntries(&store, allocator);
    defer history.deinit();
    try std.testing.expectEqual(@as(usize, 2), history.entries.len);

    var thai_only = try filterByLanguage(allocator, history.entries, lessons.Language.thai);
    defer thai_only.deinit();
    try std.testing.expectEqual(@as(usize, 1), thai_only.entries.len);
    try std.testing.expect(std.mem.eql(u8, thai_only.entries[0].lesson_slug, "slug-2"));

    var all = try filterByLanguage(allocator, history.entries, null);
    defer all.deinit();
    try std.testing.expectEqual(@as(usize, 2), all.entries.len);
}

test "reset respects confirmation toggle" {
    const allocator = std.testing.allocator;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();

    try tmp.dir.makePath("zig-typist");
    const config_dir = try tmp.dir.realpathAlloc(allocator, "zig-typist");
    const history_path = try fs.path.join(allocator, &.{ config_dir, "history.jsonl" });

    var store = HistoryStore.initWithPaths(allocator, config_dir, history_path);
    defer store.deinit();
    try store.ensureReady();

    try store.appendEntry(.{
        .timestamp_iso = "2025-01-01T00:00:00Z",
        .lesson_slug = "slug-1",
        .lesson_display_name = "Lesson One",
        .language = lessons.Language.english,
        .gross_accuracy = 0.9,
        .characters_per_minute = 240,
        .duration_ms = 1000,
    });

    const skipped = try reset(&store, false);
    try std.testing.expectEqual(ResetResult.skipped, skipped);

    var file = try std.fs.cwd().openFile(history_path, .{ .mode = .read_only });
    defer file.close();
    const contents = try file.readToEndAlloc(allocator, 1024);
    defer allocator.free(contents);
    try std.testing.expect(std.mem.containsAtLeast(u8, contents, 1, "\"slug-1\""));
}

test "reset detects read-only history" {
    if (builtin.os.tag == .windows) return; // Permission simulation unreliable on Windows CI

    const allocator = std.testing.allocator;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();

    try tmp.dir.makePath("zig-typist");
    const config_dir = try tmp.dir.realpathAlloc(allocator, "zig-typist");
    const history_path = try fs.path.join(allocator, &.{ config_dir, "history.jsonl" });

    var store = HistoryStore.initWithPaths(allocator, config_dir, history_path);
    defer store.deinit();
    try store.ensureReady();

    try store.appendEntry(.{
        .timestamp_iso = "2025-01-01T00:00:00Z",
        .lesson_slug = "slug-1",
        .lesson_display_name = "Lesson One",
        .language = lessons.Language.english,
        .gross_accuracy = 0.9,
        .characters_per_minute = 240,
        .duration_ms = 1000,
    });

    var cwd = std.fs.cwd();
    var file = try cwd.openFile(history_path, .{ .mode = .read_write });
    defer file.close();
    try file.chmod(0o444);

    const result = reset(&store, true);
    try std.testing.expectError(StatsError.ReadOnlyHistory, result);
}
