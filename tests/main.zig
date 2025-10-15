const std = @import("std");
const builtin = @import("builtin");
const typist = @import("typist");
const util = @import("util.zig");

fn writeLesson(dir: *std.fs.Dir, path: []const u8, contents: []const u8) !void {
    var file = try dir.createFile(path, .{ .truncate = true });
    defer file.close();
    try file.writeAll(contents);
}

test "catalog loads bilingual fixtures" {
    var allocator = std.testing.allocator;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();

    try tmp.dir.makePath("lessons/en");
    try tmp.dir.makePath("lessons/th");

    try writeLesson(&tmp.dir, "lessons/en/beginner-home-row-en.txt",
        \\name: Beginner Home Row (English)
        \\slug: beginner-home-row-en
        \\language: en
        \\difficulty: beginner
        \\target_wpm: 32
        \\---
        \\asdf jkl; asdf jkl;
    );

    try writeLesson(&tmp.dir, "lessons/th/beginner-home-row-th.txt",
        \\name: แป้นแถวหลัก (ไทย)
        \\slug: beginner-home-row-th
        \\language: th
        \\difficulty: beginner
        \\---
        \\ฟหกด ่าสว ฟหกด ่าสว
    );

    const root_path = try tmp.dir.realpathAlloc(allocator, ".");
    defer allocator.free(root_path);
    const assets_path = try std.fs.path.join(allocator, &.{ root_path, "lessons" });
    defer allocator.free(assets_path);

    var catalog = try typist.loadCatalog(allocator, assets_path);
    defer catalog.deinit();

    try std.testing.expectEqual(@as(usize, 2), catalog.count(null));
    try std.testing.expectEqual(@as(usize, 1), catalog.countForLanguage(.english));
    try std.testing.expectEqual(@as(usize, 1), catalog.countForLanguage(.thai));

    const english = catalog.lessonAt(.english, 0);
    try std.testing.expect(english != null);
    try util.assertValidUtf8(english.?.prompt);
}

test "tui roster renders language-scoped listings" {
    var allocator = std.testing.allocator;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();

    try tmp.dir.makePath("lessons/en");
    try tmp.dir.makePath("lessons/th");

    try writeLesson(&tmp.dir, "lessons/en/one.txt",
        \\name: English Sample
        \\slug: english-sample
        \\language: en
        \\difficulty: beginner
        \\char_count_override: 25
        \\---
        \\hello world hello world
    );

    try writeLesson(&tmp.dir, "lessons/th/one.txt",
        \\name: ไทยตัวอย่าง
        \\slug: thai-sample
        \\language: th
        \\difficulty: beginner
        \\---
        \\สวัสดีครับ
    );

    const root_path = try tmp.dir.realpathAlloc(allocator, ".");
    defer allocator.free(root_path);
    const assets_path = try std.fs.path.join(allocator, &.{ root_path, "lessons" });
    defer allocator.free(assets_path);

    var catalog = try typist.loadCatalog(allocator, assets_path);
    defer catalog.deinit();

    var buffer: [512]u8 = undefined;
    var stream = std.io.fixedBufferStream(&buffer);
    try typist.tui.renderRoster(stream.writer(), &catalog, .english);
    const english_output = stream.getWritten();
    try std.testing.expect(std.mem.containsAtLeast(u8, english_output, 1, "English Sample"));
    try std.testing.expect(!std.mem.containsAtLeast(u8, english_output, 1, "ไทยตัวอย่าง"));
}

test "thai lesson completion persists stats" {
    var allocator = std.testing.allocator;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();

    try tmp.dir.makePath("lessons/th");

    try writeLesson(&tmp.dir, "lessons/th/beginner-home-row-th.txt",
        \\name: แถวหลักระดับเริ่มต้น
        \\slug: beginner-home-row-th
        \\language: th
        \\difficulty: beginner
        \\target_wpm: 30
        \\---
        \\ฟหกด ่าสว ฟหกด ่าสว ฟหกด ่าสว
    );

    try writeLesson(&tmp.dir, "lessons/th/duplicate.txt",
        \\name: แถวหลักระดับเริ่มต้น
        \\language: th
        \\difficulty: beginner
        \\---
        \\ฟหกด ่าสว
    );

    try writeLesson(&tmp.dir, "lessons/th/duplicate-two.txt",
        \\name: แถวหลักระดับเริ่มต้น
        \\language: th
        \\difficulty: beginner
        \\---
        \\ฟหกด ่าสว รุ่นสอง
    );

    const root_path = try tmp.dir.realpathAlloc(allocator, ".");
    defer allocator.free(root_path);
    const assets_path = try std.fs.path.join(allocator, &.{ root_path, "lessons" });
    defer allocator.free(assets_path);

    var catalog = try typist.loadCatalog(allocator, assets_path);
    defer catalog.deinit();

    var buffer: [512]u8 = undefined;
    var stream = std.io.fixedBufferStream(&buffer);
    try typist.tui.renderRoster(stream.writer(), &catalog, .thai);
    const roster_output = stream.getWritten();
    try std.testing.expect(std.mem.containsAtLeast(u8, roster_output, 1, "(lesson-2)"));

    const lesson_ptr = catalog.findBySlug("beginner-home-row-th", .thai);
    try std.testing.expect(lesson_ptr != null);
    const attempt = "ฟหกด ่าสว ฟหกด ่าสว ฟหกด ่าสว";
    const metrics = try typist.practice.evaluate(lesson_ptr.?.prompt, attempt, std.time.ns_per_s * 2);
    try std.testing.expect(metrics.characters_per_minute > 0);

    var config_root = try util.TempConfigRoot.create(allocator);
    defer config_root.cleanup();
    const paths = try typist.stats.resolvePaths(allocator, config_root.path());
    var stats_store = typist.stats.HistoryStore.initWithPaths(allocator, paths.config_dir, paths.history_file);
    defer stats_store.deinit();
    try stats_store.ensureReady();

    const entry = typist.stats.SessionEntry{
        .timestamp_iso = "2025-01-01T00:00:00Z",
        .lesson_slug = lesson_ptr.?.slug,
        .lesson_display_name = lesson_ptr.?.display_name,
        .language = lesson_ptr.?.language,
        .gross_accuracy = metrics.gross_accuracy,
        .characters_per_minute = metrics.characters_per_minute,
        .duration_ms = @intCast(@divTrunc(metrics.duration_ns, std.time.ns_per_ms)),
    };
    try stats_store.appendEntry(entry);

    const history_path = try std.fs.path.join(allocator, &.{ config_root.path(), "history.jsonl" });
    defer allocator.free(history_path);
    var history_file = try std.fs.cwd().openFile(history_path, .{ .mode = .read_only });
    defer history_file.close();
    const contents = try history_file.readToEndAlloc(allocator, 4096);
    defer allocator.free(contents);
    try std.testing.expect(std.mem.containsAtLeast(u8, contents, 1, "\"lesson_slug\":\"beginner-home-row-th\""));
    try std.testing.expect(std.mem.containsAtLeast(u8, contents, 1, "\"language\":\"th\""));
}

test "english lesson completion persists stats" {
    var allocator = std.testing.allocator;
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();

    try tmp.dir.makePath("lessons/en");

    try writeLesson(&tmp.dir, "lessons/en/beginner-home-row-en.txt",
        \\name: Beginner Home Row
        \\slug: beginner-home-row-en
        \\language: en
        \\difficulty: beginner
        \\target_wpm: 32
        \\---
        \\asdf jkl; asdf jkl; asdf jkl; asdf jkl;
    );

    const root_path = try tmp.dir.realpathAlloc(allocator, ".");
    defer allocator.free(root_path);
    const assets_path = try std.fs.path.join(allocator, &.{ root_path, "lessons" });
    defer allocator.free(assets_path);

    var catalog = try typist.loadCatalog(allocator, assets_path);
    defer catalog.deinit();

    try std.testing.expectEqual(@as(usize, 1), catalog.countForLanguage(.english));

    const lesson_ptr = catalog.findBySlug("beginner-home-row-en", .english);
    try std.testing.expect(lesson_ptr != null);
    const attempt = "asdf jkl; asdf jkl; asdf jkl; asdf jkl;";
    const metrics = try typist.practice.evaluate(lesson_ptr.?.prompt, attempt, std.time.ns_per_s * 2);
    try std.testing.expect(metrics.characters_per_minute > 0);

    var config_root = try util.TempConfigRoot.create(allocator);
    defer config_root.cleanup();
    const paths = try typist.stats.resolvePaths(allocator, config_root.path());
    var stats_store = typist.stats.HistoryStore.initWithPaths(allocator, paths.config_dir, paths.history_file);
    defer stats_store.deinit();
    try stats_store.ensureReady();

    const entry = typist.stats.SessionEntry{
        .timestamp_iso = "2025-01-01T00:00:00Z",
        .lesson_slug = lesson_ptr.?.slug,
        .lesson_display_name = lesson_ptr.?.display_name,
        .language = lesson_ptr.?.language,
        .gross_accuracy = metrics.gross_accuracy,
        .characters_per_minute = metrics.characters_per_minute,
        .duration_ms = @intCast(@divTrunc(metrics.duration_ns, std.time.ns_per_ms)),
    };
    try stats_store.appendEntry(entry);

    const history_path = try std.fs.path.join(allocator, &.{ config_root.path(), "history.jsonl" });
    defer allocator.free(history_path);
    var history_file = try std.fs.cwd().openFile(history_path, .{ .mode = .read_only });
    defer history_file.close();
    const contents = try history_file.readToEndAlloc(allocator, 4096);
    defer allocator.free(contents);
    try std.testing.expect(std.mem.containsAtLeast(u8, contents, 1, "\"lesson_slug\":\"beginner-home-row-en\""));
    try std.testing.expect(std.mem.containsAtLeast(u8, contents, 1, "\"language\":\"en\""));
}

test "history table renders filtered entries and reset clears file" {
    var allocator = std.testing.allocator;
    var config_root = try util.TempConfigRoot.create(allocator);
    defer config_root.cleanup();

    const paths = try typist.stats.resolvePaths(allocator, config_root.path());
    var store = typist.stats.HistoryStore.initWithPaths(allocator, paths.config_dir, paths.history_file);
    defer store.deinit();
    try store.ensureReady();

    try store.appendEntry(.{
        .timestamp_iso = "2025-02-01T08:30:00Z",
        .lesson_slug = "beginner-home-row-en",
        .lesson_display_name = "Beginner Home Row",
        .language = typist.Language.english,
        .gross_accuracy = 0.92,
        .characters_per_minute = 260,
        .duration_ms = 1500,
    });

    try store.appendEntry(.{
        .timestamp_iso = "2025-02-02T09:45:00Z",
        .lesson_slug = "beginner-home-row-th",
        .lesson_display_name = "แถวหลักระดับเริ่มต้น",
        .language = typist.Language.thai,
        .gross_accuracy = 0.88,
        .characters_per_minute = 210,
        .duration_ms = 1750,
    });

    var history = try typist.stats.loadEntries(&store, allocator);
    defer history.deinit();

    var thai_only = try typist.stats.filterByLanguage(allocator, history.entries, typist.Language.thai);
    defer thai_only.deinit();

    var buffer: [512]u8 = undefined;
    var stream = std.io.fixedBufferStream(&buffer);
    try typist.tui.renderHistoryTable(stream.writer(), thai_only.entries);
    const rendered = stream.getWritten();
    try std.testing.expect(std.mem.containsAtLeast(u8, rendered, 1, "Date"));
    try std.testing.expect(std.mem.containsAtLeast(u8, rendered, 1, "แถวหลักระดับเริ่มต้น"));
    try std.testing.expect(!std.mem.containsAtLeast(u8, rendered, 1, "Beginner Home Row"));

    const reset_result = try typist.stats.reset(&store, true);
    try std.testing.expectEqual(typist.stats.ResetResult.performed, reset_result);

    var history_file = try std.fs.cwd().openFile(store.history_path, .{ .mode = .read_only });
    defer history_file.close();
    const contents = try history_file.readToEndAlloc(allocator, 4096);
    defer allocator.free(contents);
    try std.testing.expectEqual(@as(usize, 0), contents.len);
}

test "read-only stats append surfaces warning path" {
    if (builtin.os.tag == .windows) return;

    const allocator = std.testing.allocator;
    var config_root = try util.TempConfigRoot.create(allocator);
    defer config_root.cleanup();

    const paths = try typist.stats.resolvePaths(allocator, config_root.path());
    var store = typist.stats.HistoryStore.initWithPaths(allocator, paths.config_dir, paths.history_file);
    defer store.deinit();
    try store.ensureReady();

    try store.appendEntry(.{
        .timestamp_iso = "2025-03-01T10:00:00Z",
        .lesson_slug = "practice-one",
        .lesson_display_name = "Practice One",
        .language = typist.Language.english,
        .gross_accuracy = 0.75,
        .characters_per_minute = 150,
        .duration_ms = 2100,
    });

    var cwd = std.fs.cwd();
    var history_file = try cwd.openFile(paths.history_file, .{ .mode = .read_write });
    defer history_file.close();
    try history_file.chmod(0o444);

    const append_result = store.appendEntry(.{
        .timestamp_iso = "2025-03-02T10:00:00Z",
        .lesson_slug = "practice-two",
        .lesson_display_name = "Practice Two",
        .language = typist.Language.thai,
        .gross_accuracy = 0.8,
        .characters_per_minute = 180,
        .duration_ms = 1900,
    });
    try std.testing.expectError(typist.stats.StatsError.ReadOnlyHistory, append_result);
    try std.testing.expect(std.mem.containsAtLeast(u8, typist.stats.read_only_warning, 1, "read-only"));
}

test "lesson completion feedback under five seconds" {
    const allocator = std.testing.allocator;

    var config_root = try util.TempConfigRoot.create(allocator);
    defer config_root.cleanup();

    const paths = try typist.stats.resolvePaths(allocator, config_root.path());
    var store = typist.stats.HistoryStore.initWithPaths(allocator, paths.config_dir, paths.history_file);
    defer store.deinit();
    try store.ensureReady();

    const prompt = "asdf jkl; asdf jkl; asdf jkl;";
    const attempt = prompt;

    var timer = try std.time.Timer.start();
    const metrics = try typist.practice.evaluate(prompt, attempt, std.time.ns_per_s);

    try store.appendEntry(.{
        .timestamp_iso = "2025-04-01T12:00:00Z",
        .lesson_slug = "beginner-home-row-en",
        .lesson_display_name = "Beginner Home Row",
        .language = typist.Language.english,
        .gross_accuracy = metrics.gross_accuracy,
        .characters_per_minute = metrics.characters_per_minute,
        .duration_ms = @intCast(@divTrunc(metrics.duration_ns, std.time.ns_per_ms)),
    });

    const elapsed_ns = timer.read();
    try std.testing.expect(elapsed_ns <= 5 * std.time.ns_per_s);
}

test "history render for one hundred entries under two seconds" {
    const allocator = std.testing.allocator;

    var config_root = try util.TempConfigRoot.create(allocator);
    defer config_root.cleanup();

    const paths = try typist.stats.resolvePaths(allocator, config_root.path());
    var store = typist.stats.HistoryStore.initWithPaths(allocator, paths.config_dir, paths.history_file);
    defer store.deinit();
    try store.ensureReady();

    var i: usize = 0;
    while (i < 120) : (i += 1) {
        const slug = try std.fmt.allocPrint(allocator, "lesson-{d}", .{i});
        const name = try std.fmt.allocPrint(allocator, "Lesson {d}", .{i});
        try store.appendEntry(.{
            .timestamp_iso = "2025-04-02T12:00:00Z",
            .lesson_slug = slug,
            .lesson_display_name = name,
            .language = if ((i % 2) == 0) typist.Language.english else typist.Language.thai,
            .gross_accuracy = 0.9,
            .characters_per_minute = 240,
            .duration_ms = 1500,
        });
        allocator.free(name);
        allocator.free(slug);
    }

    var timer = try std.time.Timer.start();
    var history = try typist.stats.loadEntries(&store, allocator);
    defer history.deinit();

    var buffer: [32 * 1024]u8 = undefined;
    var stream = std.io.fixedBufferStream(&buffer);
    try typist.tui.renderHistoryTable(stream.writer(), history.entries);

    const elapsed_ns = timer.read();
    try std.testing.expect(elapsed_ns <= 2 * std.time.ns_per_s);
}
