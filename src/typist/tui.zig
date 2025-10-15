const std = @import("std");
const mem = std.mem;
const heap = std.heap;
const lessons = @import("lessons.zig");
const stats = @import("stats.zig");

fn readFromFileReader(reader: *std.fs.File.Reader, buffer: []u8) std.io.Reader.Error!usize {
    if (buffer.len == 0) return 0;
    var io_reader = &reader.interface;
    var parts = [_][]u8{buffer};
    return io_reader.readVec(parts[0..]);
}

pub fn renderRoster(writer: anytype, catalog: *const lessons.Catalog, active_language: ?lessons.Language) !void {
    var filtered = std.ArrayListUnmanaged(*const lessons.Lesson){};
    defer filtered.deinit(heap.page_allocator);

    for (catalog.items()) |*lesson| {
        if (active_language) |lang| {
            if (lesson.language != lang) continue;
        }
        try filtered.append(heap.page_allocator, lesson);
    }

    const total = filtered.items.len;
    if (active_language) |lang| {
        switch (lang) {
            .english => try writer.print("Loaded {d} English lesson(s).\n", .{total}),
            .thai => try writer.print("Loaded {d} Thai lesson(s).\n", .{total}),
        }
    } else {
        try writer.print("Loaded {d} total lesson(s).\n", .{total});
    }

    if (total == 0) {
        try writer.print("No lessons available for the current selection.\n", .{});
        return;
    }

    var index: usize = 0;
    for (filtered.items) |lesson_ptr| {
        const lesson = lesson_ptr.*;
        index += 1;
        const duplicate = hasDuplicateName(filtered.items, index - 1);
        if (duplicate) {
            try writer.print("{d}) {s} ({s}) [{s}] ({d} chars) — {s}\n", .{
                index,
                lesson.display_name,
                lesson.slug,
                lessons.difficultyLabel(lesson.difficulty),
                lesson.char_count,
                lessons.languageLabel(lesson.language),
            });
            continue;
        }
        try writer.print("{d}) {s} [{s}] ({d} chars) — {s}\n", .{
            index,
            lesson.display_name,
            lessons.difficultyLabel(lesson.difficulty),
            lesson.char_count,
            lessons.languageLabel(lesson.language),
        });
    }
}

pub fn renderHistoryTable(writer: anytype, entries: []const stats.SessionEntry) !void {
    const date_width: usize = 24;
    const lang_width: usize = 4;
    const accuracy_width: usize = "Accuracy".len;
    var lesson_width: usize = "Lesson".len;
    for (entries) |entry| {
        if (entry.lesson_display_name.len > lesson_width) {
            lesson_width = entry.lesson_display_name.len;
        }
    }

    try padPrint(writer, "Date", date_width);
    try writer.print("  ", .{});
    try padPrint(writer, "Lesson", lesson_width);
    try writer.print("  ", .{});
    try padPrint(writer, "Lang", lang_width);
    try writer.print("  ", .{});
    try padPrint(writer, "Accuracy", accuracy_width);
    try writer.print("  CPM\n", .{});

    if (entries.len == 0) {
        try writer.print("No recorded sessions yet.\n", .{});
        return;
    }

    for (entries) |entry| {
        const accuracy_percent = entry.gross_accuracy * 100.0;

        try padPrint(writer, entry.timestamp_iso, date_width);
        try writer.print("  ", .{});
        try padPrint(writer, entry.lesson_display_name, lesson_width);
        try writer.print("  ", .{});
        try padPrint(writer, lessons.languageCode(entry.language), lang_width);
        try writer.print("  ", .{});

        var accuracy_buf: [16]u8 = undefined;
        const accuracy_text = try std.fmt.bufPrint(&accuracy_buf, "{d:.2}%", .{accuracy_percent});
        try padPrint(writer, accuracy_text, accuracy_width);
        try writer.print("  ", .{});

        var cpm_buf: [16]u8 = undefined;
        const cpm_text = try std.fmt.bufPrint(&cpm_buf, "{d:.2}", .{entry.characters_per_minute});
        try writer.print("{s}\n", .{cpm_text});
    }
}

pub fn confirmationPrompt(allocator: mem.Allocator, input: *std.fs.File, writer: anytype, question: []const u8) !bool {
    try writer.print("{s} Type 'yes' to confirm: ", .{question});
    var buffer = std.ArrayListUnmanaged(u8){};
    defer buffer.deinit(allocator);

    var temp: [1]u8 = undefined;
    while (true) {
        const read_bytes = try input.read(&temp);
        if (read_bytes == 0) {
            if (buffer.items.len == 0) return false;
            break;
        }

        const byte = temp[0];
        if (byte == '\n') break;
        if (byte == '\r') continue;
        if (buffer.items.len >= 2048) return error.LineTooLong;
        try buffer.append(allocator, byte);
    }

    const owned = try buffer.toOwnedSlice(allocator);
    defer allocator.free(owned);

    const trimmed = mem.trim(u8, owned, " \r\n\t");
    if (trimmed.len == 0) return false;
    return std.ascii.eqlIgnoreCase(trimmed, "yes");
}

fn hasDuplicateName(list: []const *const lessons.Lesson, position: usize) bool {
    const target = list[position].*.display_name;
    const target_language = list[position].*.language;
    var occurrences: usize = 0;
    for (list) |lesson_ptr| {
        const lesson = lesson_ptr.*;
        if (lesson.language != target_language) continue;
        if (mem.eql(u8, lesson.display_name, target)) {
            occurrences += 1;
            if (occurrences > 1) return true;
        }
    }
    return false;
}

fn padPrint(writer: anytype, text: []const u8, width: usize) !void {
    try writer.print("{s}", .{text});
    if (text.len < width) {
        var remaining = width - text.len;
        while (remaining > 0) : (remaining -= 1) {
            try writer.print(" ", .{});
        }
    }
}
