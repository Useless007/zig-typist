const std = @import("std");

const mem = std.mem;
const fs = std.fs;
const ascii = std.ascii;
const fmt = std.fmt;

pub const Language = enum { english, thai };

pub fn languageLabel(language: Language) []const u8 {
    return switch (language) {
        .english => "English",
        .thai => "Thai",
    };
}

pub fn languageCode(language: Language) []const u8 {
    return switch (language) {
        .english => "en",
        .thai => "th",
    };
}

pub fn parseLanguage(value: []const u8) !Language {
    if (ascii.eqlIgnoreCase(value, "en") or ascii.eqlIgnoreCase(value, "english")) return .english;
    if (ascii.eqlIgnoreCase(value, "th") or ascii.eqlIgnoreCase(value, "thai")) return .thai;
    return error.UnsupportedLanguageCode;
}

pub const Difficulty = enum { beginner, intermediate, advanced };

pub fn difficultyLabel(difficulty: Difficulty) []const u8 {
    return switch (difficulty) {
        .beginner => "beginner",
        .intermediate => "intermediate",
        .advanced => "advanced",
    };
}

pub fn parseDifficulty(value: []const u8) !Difficulty {
    if (ascii.eqlIgnoreCase(value, "beginner")) return .beginner;
    if (ascii.eqlIgnoreCase(value, "intermediate")) return .intermediate;
    if (ascii.eqlIgnoreCase(value, "advanced")) return .advanced;
    return error.UnsupportedDifficulty;
}

pub fn defaultTargetWpm(difficulty: Difficulty) u16 {
    return switch (difficulty) {
        .beginner => 35,
        .intermediate => 50,
        .advanced => 65,
    };
}

pub const Lesson = struct {
    slug: []const u8,
    display_name: []const u8,
    language: Language,
    difficulty: Difficulty,
    target_wpm: u16,
    char_count: usize,
    prompt: []const u8,
    source_path: []const u8,
};

pub const Catalog = struct {
    allocator: mem.Allocator,
    arena: std.heap.ArenaAllocator,
    lessons: std.ArrayListUnmanaged(Lesson) = .{},

    pub fn init(allocator: mem.Allocator) Catalog {
        return .{
            .allocator = allocator,
            .arena = std.heap.ArenaAllocator.init(allocator),
        };
    }

    pub fn deinit(self: *Catalog) void {
        self.lessons.deinit(self.allocator);
        self.arena.deinit();
    }

    pub fn clear(self: *Catalog) void {
        self.lessons.clearRetainingCapacity();
        self.arena.deinit();
        self.arena = std.heap.ArenaAllocator.init(self.allocator);
    }

    pub fn loadFromAssets(self: *Catalog, assets_dir: []const u8) !void {
        self.clear();

        var cwd = fs.cwd();
        var root_dir = try cwd.openDir(assets_dir, .{ .iterate = true });
        defer root_dir.close();

        var it = root_dir.iterate();
        while (try it.next()) |entry| {
            if (entry.kind != .directory) continue;
            const lang = parseLanguage(entry.name) catch continue;
            try self.loadLanguageDir(assets_dir, entry.name, lang);
        }
    }

    fn loadLanguageDir(self: *Catalog, assets_dir: []const u8, dirname: []const u8, language: Language) !void {
        const lang_path = try fs.path.join(self.allocator, &.{ assets_dir, dirname });
        defer self.allocator.free(lang_path);

        var cwd = fs.cwd();
        var dir = try cwd.openDir(lang_path, .{ .iterate = true });
        defer dir.close();

        var it = dir.iterate();
        while (try it.next()) |entry| {
            if (entry.kind != .file) continue;
            if (!mem.endsWith(u8, entry.name, ".txt")) continue;

            const file_path = try fs.path.join(self.allocator, &.{ lang_path, entry.name });
            defer self.allocator.free(file_path);
            try self.loadLessonFile(file_path, language);
        }
    }

    fn loadLessonFile(self: *Catalog, path: []const u8, language_hint: Language) !void {
        const contents = try fs.cwd().readFileAlloc(self.allocator, path, 1024 * 1024);
        defer self.allocator.free(contents);

        var metadata = Metadata{};
        var cursor: usize = 0;
        var header_finished = false;
        while (!header_finished) {
            if (cursor >= contents.len) break;

            const line_end = mem.indexOfScalarPos(u8, contents, cursor, '\n') orelse contents.len;
            const raw_line = contents[cursor..line_end];
            const trimmed_line = mem.trimRight(u8, raw_line, "\r");
            const trimmed = mem.trim(u8, trimmed_line, " \t");
            cursor = if (line_end == contents.len) contents.len else line_end + 1;

            if (trimmed.len == 0) continue;
            if (mem.eql(u8, trimmed, "---")) {
                header_finished = true;
                break;
            }

            const colon_index = mem.indexOfScalar(u8, trimmed, ':') orelse return error.InvalidMetadataLine;
            const key = mem.trim(u8, trimmed[0..colon_index], " \t");
            const value = mem.trim(u8, trimmed[colon_index + 1 ..], " \t");
            try metadata.ingest(self, key, value);
        }

        if (!header_finished) return error.MissingMetadataTerminator;
        const prompt_slice = mem.trim(u8, contents[cursor..], "\r\n");
        if (prompt_slice.len == 0) return error.EmptyPrompt;

        const stored_prompt = try self.storeSlice(prompt_slice);
        const stored_path = try self.storeSlice(path);

        const display_name = metadata.name orelse return error.MissingName;
        const difficulty = metadata.difficulty orelse return error.MissingDifficulty;
        const lesson_language = metadata.language orelse language_hint;
        if (lesson_language != language_hint) return error.LanguageMismatch;

        const slug_value = try metadata.resolveSlug(self, display_name, lesson_language);

        if (self.findBySlug(slug_value, lesson_language)) |_| {
            return error.DuplicateSlug;
        }

        const char_count = metadata.char_count_override orelse countCodepoints(prompt_slice);
        const target_wpm = metadata.target_wpm orelse defaultTargetWpm(difficulty);

        const lesson = Lesson{
            .slug = slug_value,
            .display_name = display_name,
            .language = lesson_language,
            .difficulty = difficulty,
            .target_wpm = target_wpm,
            .char_count = char_count,
            .prompt = stored_prompt,
            .source_path = stored_path,
        };

        try self.lessons.append(self.allocator, lesson);
    }

    fn storeSlice(self: *Catalog, value: []const u8) ![]const u8 {
        const arena_alloc = self.arena.allocator();
        return try arena_alloc.dupe(u8, value);
    }

    pub fn items(self: *const Catalog) []const Lesson {
        return self.lessons.items;
    }

    pub fn count(self: *const Catalog, language: ?Language) usize {
        if (language == null) return self.lessons.items.len;
        var total: usize = 0;
        for (self.lessons.items) |lesson| {
            if (lesson.language == language.?) total += 1;
        }
        return total;
    }

    pub fn countForLanguage(self: *const Catalog, language: Language) usize {
        var total: usize = 0;
        for (self.lessons.items) |lesson| {
            if (lesson.language == language) total += 1;
        }
        return total;
    }

    pub fn findBySlug(self: *const Catalog, slug: []const u8, language: ?Language) ?*const Lesson {
        for (self.lessons.items) |*lesson| {
            if (!mem.eql(u8, lesson.slug, slug)) continue;
            if (language) |lang| {
                if (lesson.language != lang) continue;
            }
            return lesson;
        }
        return null;
    }

    pub fn lessonAt(self: *const Catalog, language: Language, index: usize) ?*const Lesson {
        var cursor: usize = 0;
        for (self.lessons.items) |*lesson| {
            if (lesson.language != language) continue;
            if (cursor == index) return lesson;
            cursor += 1;
        }
        return null;
    }

    fn ensureUniqueSlug(self: *Catalog, base_slug: []const u8, language: Language) ![]const u8 {
        if (self.findBySlug(base_slug, language) == null) {
            return base_slug;
        }

        var counter: usize = 2;
        const arena_alloc = self.arena.allocator();
        while (true) : (counter += 1) {
            const candidate = try fmt.allocPrint(arena_alloc, "{s}-{d}", .{ base_slug, counter });
            if (self.findBySlug(candidate, language) == null) {
                return candidate;
            }
        }
    }
};

const Metadata = struct {
    name: ?[]const u8 = null,
    slug: ?[]const u8 = null,
    language: ?Language = null,
    difficulty: ?Difficulty = null,
    target_wpm: ?u16 = null,
    char_count_override: ?usize = null,

    fn ingest(self: *Metadata, catalog: *Catalog, key: []const u8, value: []const u8) !void {
        if (mem.eql(u8, key, "name")) {
            self.name = try catalog.storeSlice(value);
            return;
        }
        if (mem.eql(u8, key, "slug")) {
            const arena_alloc = catalog.arena.allocator();
            const slug_temp = try slugifyAlloc(arena_alloc, value);
            self.slug = try catalog.storeSlice(slug_temp);
            return;
        }
        if (mem.eql(u8, key, "language")) {
            self.language = try parseLanguage(value);
            return;
        }
        if (mem.eql(u8, key, "difficulty")) {
            self.difficulty = try parseDifficulty(value);
            return;
        }
        if (mem.eql(u8, key, "target_wpm")) {
            self.target_wpm = try parseUnsigned(u16, value);
            return;
        }
        if (mem.eql(u8, key, "char_count_override")) {
            self.char_count_override = try parseUnsigned(usize, value);
            return;
        }
    }

    fn resolveSlug(self: *Metadata, catalog: *Catalog, display_name: []const u8, language: Language) ![]const u8 {
        if (self.slug) |explicit| {
            if (catalog.findBySlug(explicit, language)) |_| {
                return error.DuplicateSlug;
            }
            return explicit;
        }
        const arena_alloc = catalog.arena.allocator();
        const base_slug = try slugifyAlloc(arena_alloc, display_name);
        return try catalog.ensureUniqueSlug(base_slug, language);
    }
};

fn parseUnsigned(comptime T: type, value: []const u8) !T {
    return std.fmt.parseInt(T, value, 10) catch return error.InvalidNumber;
}

fn slugifyAlloc(allocator: mem.Allocator, input: []const u8) ![]u8 {
    var buffer = std.ArrayListUnmanaged(u8){};
    defer buffer.deinit(allocator);

    var last_dash = false;
    for (input) |c| {
        if (ascii.isAlphanumeric(c)) {
            try buffer.append(allocator, ascii.toLower(c));
            last_dash = false;
        } else if (c == ' ' or c == '-' or c == '_' or c == '/') {
            if (!last_dash and buffer.items.len > 0) {
                try buffer.append(allocator, '-');
                last_dash = true;
            }
        }
    }

    while (buffer.items.len > 0 and buffer.items[buffer.items.len - 1] == '-') {
        _ = buffer.pop();
    }

    if (buffer.items.len == 0) try buffer.appendSlice(allocator, "lesson");

    return buffer.toOwnedSlice(allocator);
}

fn countCodepoints(text: []const u8) usize {
    var view = std.unicode.Utf8View.init(text) catch return text.len;
    var it = view.iterator();
    var tally: usize = 0;
    while (it.nextCodepoint()) |_| tally += 1;
    return tally;
}

pub fn loadCatalog(allocator: mem.Allocator, assets_dir: ?[]const u8) !Catalog {
    var catalog = Catalog.init(allocator);
    errdefer catalog.deinit();
    try catalog.loadFromAssets(assets_dir orelse defaultAssetsRoot);
    return catalog;
}

const defaultAssetsRoot = "assets/lessons";

pub const LoadError = error{
    UnsupportedLanguageCode,
    UnsupportedDifficulty,
    InvalidMetadataLine,
    MissingMetadataTerminator,
    MissingName,
    MissingDifficulty,
    InvalidNumber,
    EmptyPrompt,
    DuplicateSlug,
    LanguageMismatch,
};

test "duplicate display names produce unique slugs" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();

    try tmp.dir.makePath("lessons/th");

    const file_one =
        \\name: Shared Display
        \\language: th
        \\difficulty: beginner
        \\---
        \\ฟหกด ่าสว
    ;
    const file_two =
        \\name: Shared Display
        \\language: th
        \\difficulty: beginner
        \\---
        \\ฟหกด ่าสว ชุดที่สอง
    ;

    try writeLesson(&tmp.dir, "lessons/th/one.txt", file_one);
    try writeLesson(&tmp.dir, "lessons/th/two.txt", file_two);

    const root_path = try tmp.dir.realpathAlloc(std.testing.allocator, ".");
    defer std.testing.allocator.free(root_path);
    const assets_path = try std.fs.path.join(std.testing.allocator, &.{ root_path, "lessons" });
    defer std.testing.allocator.free(assets_path);

    const allocator = std.testing.allocator;
    var catalog = try loadCatalog(allocator, assets_path);
    defer catalog.deinit();

    try std.testing.expectEqual(@as(usize, 2), catalog.countForLanguage(.thai));
    const first = catalog.lessonAt(.thai, 0);
    const second = catalog.lessonAt(.thai, 1);
    try std.testing.expect(first != null and second != null);
    try std.testing.expect(!std.mem.eql(u8, first.?.slug, second.?.slug));
}

test "catalog maintains bilingual parity counts" {
    var tmp = std.testing.tmpDir(.{});
    defer tmp.cleanup();

    try tmp.dir.makePath("lessons/en");
    try tmp.dir.makePath("lessons/th");

    const english_one =
        \\name: Beginner Home Row (English)
        \\slug: beginner-home-row-en
        \\language: en
        \\difficulty: beginner
        \\---
        \\asdf jkl; asdf jkl;
    ;
    const english_two =
        \\name: Intermediate Words (English)
        \\slug: intermediate-words-en
        \\language: en
        \\difficulty: intermediate
        \\---
        \\practice typing words accurately every day
    ;
    const thai_one =
        \\name: แถวหลักระดับเริ่มต้น
        \\slug: beginner-home-row-th
        \\language: th
        \\difficulty: beginner
        \\---
        \\ฟหกด ่าสว ฟหกด ่าสว
    ;
    const thai_two =
        \\name: ฝึกคำผสม
        \\slug: intermediate-words-th
        \\language: th
        \\difficulty: intermediate
        \\---
        \\พิมพ์คำผสมให้แม่นยำทุกวัน
    ;

    try writeLesson(&tmp.dir, "lessons/en/one.txt", english_one);
    try writeLesson(&tmp.dir, "lessons/en/two.txt", english_two);
    try writeLesson(&tmp.dir, "lessons/th/one.txt", thai_one);
    try writeLesson(&tmp.dir, "lessons/th/two.txt", thai_two);

    const root_path = try tmp.dir.realpathAlloc(std.testing.allocator, ".");
    defer std.testing.allocator.free(root_path);
    const assets_path = try std.fs.path.join(std.testing.allocator, &.{ root_path, "lessons" });
    defer std.testing.allocator.free(assets_path);

    var catalog = try loadCatalog(std.testing.allocator, assets_path);
    defer catalog.deinit();

    try std.testing.expectEqual(@as(usize, 4), catalog.count(null));
    try std.testing.expectEqual(@as(usize, 2), catalog.countForLanguage(.english));
    try std.testing.expectEqual(@as(usize, 2), catalog.countForLanguage(.thai));

    try std.testing.expect(catalog.findBySlug("beginner-home-row-en", .english) != null);
    try std.testing.expect(catalog.findBySlug("intermediate-words-en", .english) != null);
    try std.testing.expect(catalog.findBySlug("beginner-home-row-th", .thai) != null);
    try std.testing.expect(catalog.findBySlug("intermediate-words-th", .thai) != null);
}

fn writeLesson(dir: *std.fs.Dir, path: []const u8, contents: []const u8) !void {
    var file = try dir.createFile(path, .{ .truncate = true });
    defer file.close();
    try file.writeAll(contents);
}
