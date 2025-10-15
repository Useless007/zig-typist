const std = @import("std");
const typist = @import("typist");

pub const LineReadError = error{
    LineTooLong,
};

fn readLineAlloc(file: *std.fs.File, allocator: std.mem.Allocator, max_size: usize) !?[]u8 {
    var list = std.ArrayListUnmanaged(u8){};
    defer list.deinit(allocator);

    var temp: [1]u8 = undefined;
    while (true) {
        const read_bytes = try file.read(&temp);
        if (read_bytes == 0) {
            if (list.items.len == 0) return null;
            break;
        }

        const byte = temp[0];
        if (byte == '\n') break;
        if (byte == '\r') continue;
        if (list.items.len >= max_size) return LineReadError.LineTooLong;
        try list.append(allocator, byte);
    }

    return try list.toOwnedSlice(allocator);
}

const StdoutWriter = struct {
    file: std.fs.File,
    allocator: std.mem.Allocator,

    pub fn default(allocator: std.mem.Allocator) StdoutWriter {
        return .{ .file = std.fs.File.stdout(), .allocator = allocator };
    }

    pub fn fromFile(file: std.fs.File, allocator: std.mem.Allocator) StdoutWriter {
        return .{ .file = file, .allocator = allocator };
    }

    pub fn print(self: *StdoutWriter, comptime format: []const u8, args: anytype) !void {
        const text = try std.fmt.allocPrint(self.allocator, format, args);
        defer self.allocator.free(text);
        try self.file.writeAll(text);
    }

    pub fn flush(self: *StdoutWriter) !void {
        _ = self;
    }
};

const InputDevice = struct {
    file: std.fs.File,
    owns: bool,
};

fn acquireInputDevice() InputDevice {
    var stdin_file = std.fs.File.stdin();
    if (stdin_file.isTty()) {
        return .{ .file = stdin_file, .owns = false };
    }
    if (std.fs.openFileAbsolute("/dev/tty", .{ .mode = .read_write })) |tty| {
        return .{ .file = tty, .owns = true };
    } else |_| {
        return .{ .file = stdin_file, .owns = false };
    }
}

pub const AppOptions = struct {
    assets_dir: ?[]const u8 = null,
    stats_dir: ?[]const u8 = null,
};

pub const App = struct {
    allocator: std.mem.Allocator,
    catalog: typist.Catalog,
    stats: typist.stats.HistoryStore,
    active_language: typist.Language = .english,
    input_file: std.fs.File,
    owns_input_file: bool,
    language_state_path: []const u8,

    pub fn init(allocator: std.mem.Allocator, options: AppOptions) !App {
        var catalog = try typist.loadCatalog(allocator, options.assets_dir);
        errdefer catalog.deinit();

        var stats_store = blk: {
            if (options.stats_dir) |override_root| {
                const paths = try typist.stats.resolvePaths(allocator, override_root);
                break :blk typist.stats.HistoryStore.initWithPaths(allocator, paths.config_dir, paths.history_file);
            } else {
                break :blk try typist.stats.HistoryStore.init(allocator);
            }
        };
        errdefer stats_store.deinit();

        const language_state_path = try std.fs.path.join(allocator, &.{ stats_store.config_dir, "active-language" });
        errdefer allocator.free(language_state_path);

        const persisted_language = loadPersistedLanguage(allocator, language_state_path);

        const input = acquireInputDevice();

        return .{
            .allocator = allocator,
            .catalog = catalog,
            .stats = stats_store,
            .active_language = persisted_language,
            .input_file = input.file,
            .owns_input_file = input.owns,
            .language_state_path = language_state_path,
        };
    }

    pub fn deinit(self: *App) void {
        self.catalog.deinit();
        self.stats.deinit();
        if (self.owns_input_file) {
            self.input_file.close();
        }
        self.allocator.free(self.language_state_path);
    }

    pub fn run(self: *App, script_commands: []const []const u8) !void {
        var stdout = if (self.owns_input_file)
            StdoutWriter.fromFile(self.input_file, self.allocator)
        else
            StdoutWriter.default(self.allocator);

        const interactive = self.input_file.isTty();

        try stdout.print("Welcome to zig-typist.\n", .{});
        try stdout.flush();
        try self.printHelp(&stdout);
        try stdout.flush();
        try typist.tui.renderRoster(&stdout, &self.catalog, self.active_language);
        try stdout.flush();

        if (script_commands.len > 0) {
            var keep_running = true;
            for (script_commands) |cmd| {
                const trimmed_cmd = std.mem.trim(u8, cmd, " \r\n\t");
                if (trimmed_cmd.len == 0) continue;
                const continue_running = try self.handleCommand(trimmed_cmd, &stdout);
                try stdout.flush();
                if (!continue_running) {
                    keep_running = false;
                    break;
                }
            }
            if (!keep_running) return;
            if (!interactive) {
                try stdout.print("Interactive input unavailable; exiting after scripted commands.\n", .{});
                try stdout.flush();
                return;
            }
        } else if (!interactive) {
            try stdout.print(
                "Interactive input is not available in this environment. Rerun with commands, e.g., 'zig build run -- \"list\"'.\n",
                .{},
            );
            try stdout.flush();
            return;
        }

        while (true) {
            try stdout.print("\n[{s}] zig-typist> ", .{typist.languageCode(self.active_language)});
            try stdout.flush();
            const maybe_line = readLineAlloc(&self.input_file, self.allocator, 8192) catch |err| {
                if (err == LineReadError.LineTooLong) {
                    try stdout.print("Input exceeded maximum length; please try again.\n", .{});
                    continue;
                }
                return err;
            };
            const line = maybe_line orelse {
                try stdout.print("\nReceived EOF. Exiting...\n", .{});
                try stdout.flush();
                break;
            };
            defer self.allocator.free(line);

            const trimmed = std.mem.trim(u8, line, " \r\n\t");
            if (trimmed.len == 0) continue;

            if (!(try self.handleCommand(trimmed, &stdout))) break;
            try stdout.flush();
        }

        try stdout.flush();
    }

    fn printHelp(_: *App, stdout: *StdoutWriter) !void {
        try stdout.print(
            \\Commands:
            \\  list               Show lessons for the active language
            \\  lang [en|th]       Switch active language (default: en)
            \\  start <slug|#>     Begin a lesson by slug or roster number
            \\  history [lang]     Show session history (optionally filter by language)
            \\  reset history      Clear stored history after confirmation
            \\  help               Show this help message
            \\  quit               Exit the trainer
            \\
        , .{});
    }

    fn handleCommand(self: *App, command: []const u8, stdout: *StdoutWriter) !bool {
        var tokens = std.mem.tokenizeAny(u8, command, " \t");
        const first = tokens.next() orelse return true;

        if (std.ascii.eqlIgnoreCase(first, "quit") or std.ascii.eqlIgnoreCase(first, "exit")) {
            try stdout.print("See you next time. Keep practicing!\n", .{});
            return false;
        }
        if (std.ascii.eqlIgnoreCase(first, "help")) {
            try self.printHelp(stdout);
            return true;
        }
        if (std.ascii.eqlIgnoreCase(first, "list")) {
            try typist.tui.renderRoster(stdout, &self.catalog, self.active_language);
            return true;
        }
        if (std.ascii.eqlIgnoreCase(first, "lang")) {
            const code = tokens.next() orelse {
                try stdout.print("Current language: {s}\n", .{typist.languageLabel(self.active_language)});
                return true;
            };
            if (std.ascii.eqlIgnoreCase(code, "en")) {
                self.active_language = .english;
                try stdout.print("Switched to English lessons.\n", .{});
                try typist.tui.renderRoster(stdout, &self.catalog, self.active_language);
                self.persistActiveLanguage(stdout);
                return true;
            }
            if (std.ascii.eqlIgnoreCase(code, "th")) {
                self.active_language = .thai;
                try stdout.print("Switched to Thai lessons.\n", .{});
                try typist.tui.renderRoster(stdout, &self.catalog, self.active_language);
                self.persistActiveLanguage(stdout);
                return true;
            }
            try stdout.print("Unknown language option: {s}. Use 'en' or 'th'.\n", .{code});
            return true;
        }
        if (std.ascii.eqlIgnoreCase(first, "start")) {
            const selector = tokens.next() orelse {
                try stdout.print("Usage: start <lesson-slug|number>\n", .{});
                return true;
            };
            const lesson = self.selectLesson(selector) orelse {
                try stdout.print("Cannot find lesson '{s}' for {s}.\n", .{ selector, typist.languageLabel(self.active_language) });
                return true;
            };
            try self.startLessonInteractive(lesson, stdout);
            return true;
        }

        if (std.ascii.eqlIgnoreCase(first, "history")) {
            const maybe_lang = tokens.next();
            if (maybe_lang != null and tokens.next() != null) {
                try stdout.print("Usage: history [en|th]\n", .{});
                return true;
            }

            var filter_lang: ?typist.Language = null;
            if (maybe_lang) |code| {
                filter_lang = parseLanguageToken(code) orelse {
                    try stdout.print("Unknown language option: {s}. Use 'en' or 'th'.\n", .{code});
                    return true;
                };
            }

            var history = typist.stats.loadEntries(&self.stats, self.allocator) catch |err| {
                if (err == typist.stats.StatsError.CorruptedHistory) {
                    try stdout.print("Warning: history file appears corrupted; unable to display entries.\n", .{});
                } else {
                    try stdout.print("Warning: could not read history ({s}).\n", .{@errorName(err)});
                }
                return true;
            };
            defer history.deinit();

            var filtered = try typist.stats.filterByLanguage(self.allocator, history.entries, filter_lang);
            defer filtered.deinit();

            try typist.tui.renderHistoryTable(stdout, filtered.entries);
            return true;
        }

        if (std.ascii.eqlIgnoreCase(first, "reset")) {
            const target = tokens.next() orelse {
                try stdout.print("Usage: reset history\n", .{});
                return true;
            };
            if (!std.ascii.eqlIgnoreCase(target, "history") or tokens.next() != null) {
                try stdout.print("Usage: reset history\n", .{});
                return true;
            }

            const confirmed = typist.tui.confirmationPrompt(self.allocator, &self.input_file, stdout, "Reset history will erase all recorded sessions.") catch |err| {
                if (err == error.LineTooLong) {
                    try stdout.print("Confirmation response too long; please reply with 'yes'.\n", .{});
                    return true;
                }
                return err;
            };
            const outcome = typist.stats.reset(&self.stats, confirmed) catch |err| {
                if (typist.stats.isReadOnlyError(err)) {
                    try stdout.print("Unable to clear history; please check file permissions.\n", .{});
                } else {
                    try stdout.print("Unable to clear history ({s}).\n", .{@errorName(err)});
                }
                return true;
            };

            switch (outcome) {
                .performed => try stdout.print("History cleared.\n", .{}),
                .skipped => try stdout.print("Reset cancelled.\n", .{}),
            }
            return true;
        }

        try stdout.print("Unrecognized command: {s}. Type 'help' for options.\n", .{command});
        return true;
    }

    fn selectLesson(self: *App, token: []const u8) ?*const typist.Lesson {
        if (std.fmt.parseInt(usize, token, 10)) |position| {
            if (position == 0) return null;
            return self.catalog.lessonAt(self.active_language, position - 1);
        } else |_| {}

        return self.catalog.findBySlug(token, self.active_language);
    }

    fn parseLanguageToken(code: []const u8) ?typist.Language {
        if (std.ascii.eqlIgnoreCase(code, "en")) return .english;
        if (std.ascii.eqlIgnoreCase(code, "th")) return .thai;
        return null;
    }

    fn startLessonInteractive(self: *App, lesson: *const typist.Lesson, stdout: *StdoutWriter) !void {
        try stdout.print(
            "---\nLesson: {s}\nSlug: {s}\nLanguage: {s}\nTarget WPM: {d}\nPrompt:\n{s}\n---\nWhen you are ready, type the prompt and press Enter.\n> ",
            .{ lesson.display_name, lesson.slug, typist.languageLabel(lesson.language), lesson.target_wpm, lesson.prompt },
        );
        try stdout.flush();

        const start_ns = std.time.nanoTimestamp();
        const maybe_attempt = readLineAlloc(&self.input_file, self.allocator, 16384) catch |err| {
            if (err == LineReadError.LineTooLong) {
                try stdout.print("Entry exceeded maximum length; lesson cancelled.\n", .{});
                return;
            }
            return err;
        };
        const owned_attempt = maybe_attempt orelse {
            try stdout.print("No input captured. Lesson cancelled.\n", .{});
            return;
        };
        defer self.allocator.free(owned_attempt);

        const end_ns = std.time.nanoTimestamp();
        const trimmed = std.mem.trim(u8, owned_attempt, "\r\n");
        if (trimmed.len == 0) {
            try stdout.print("No input captured. Lesson cancelled.\n", .{});
            return;
        }

        const duration_ns = if (end_ns > start_ns) @as(u64, @intCast(end_ns - start_ns)) else 0;
        const metrics = try self.recordLessonAttempt(lesson, trimmed, duration_ns, stdout);

        const duration_seconds = @as(f32, @floatFromInt(metrics.duration_ns)) / @as(f32, @floatFromInt(std.time.ns_per_s));
        const accuracy_percent = metrics.gross_accuracy * 100.0;

        try stdout.print(
            "Result → Accuracy: {d:.2}% | CPM: {d:.2} | Duration: {d:.2}s | Characters: {d}\n",
            .{ accuracy_percent, metrics.characters_per_minute, duration_seconds, metrics.total_codepoints },
        );

        const wpm_delta = metrics.words_per_minute - @as(f32, @floatFromInt(lesson.target_wpm));
        if (wpm_delta >= 0) {
            try stdout.print("Great job! You met the target speed.\n", .{});
        } else {
            try stdout.print("Keep practicing! You're {d:.2} WPM away from the target.\n", .{-wpm_delta});
        }
    }

    pub fn recordLessonAttempt(self: *App, lesson: *const typist.Lesson, attempt: []const u8, duration_ns: u64, stdout: *StdoutWriter) !typist.practice.Metrics {
        const metrics = try typist.practice.evaluate(lesson.prompt, attempt, duration_ns);
        const timestamp = try nowIso8601(self.allocator);
        defer self.allocator.free(timestamp);

        const entry = typist.stats.SessionEntry{
            .timestamp_iso = timestamp,
            .lesson_slug = lesson.slug,
            .lesson_display_name = lesson.display_name,
            .language = lesson.language,
            .gross_accuracy = metrics.gross_accuracy,
            .characters_per_minute = metrics.characters_per_minute,
            .duration_ms = @intCast(@divTrunc(metrics.duration_ns, std.time.ns_per_ms)),
        };

        self.stats.ensureReady() catch |err| {
            if (typist.stats.isReadOnlyError(err)) {
                try stdout.print("{s}", .{typist.stats.read_only_warning});
            } else {
                try stdout.print("Warning: failed to prepare history directory ({s}).\n", .{@errorName(err)});
            }
            return metrics;
        };

        self.stats.appendEntry(entry) catch |err| {
            if (typist.stats.isReadOnlyError(err)) {
                try stdout.print("{s}", .{typist.stats.read_only_warning});
            } else {
                try stdout.print("Warning: could not persist stats ({s}).\n", .{@errorName(err)});
            }
            return metrics;
        };

        try stdout.print("Saved session to history log.\n", .{});

        return metrics;
    }

    fn persistActiveLanguage(self: *App, stdout: *StdoutWriter) void {
        var cwd = std.fs.cwd();
        cwd.makePath(self.stats.config_dir) catch |err| {
            warnPersistFailure(stdout, err);
            return;
        };

        var file = cwd.createFile(self.language_state_path, .{ .truncate = true }) catch |err| {
            warnPersistFailure(stdout, err);
            return;
        };
        defer file.close();

        const code = typist.languageCode(self.active_language);
        file.writeAll(code) catch |err| {
            warnPersistFailure(stdout, err);
            return;
        };
        file.writeAll("\n") catch |err| {
            warnPersistFailure(stdout, err);
            return;
        };
    }
};

fn warnPersistFailure(stdout: *StdoutWriter, err: anyerror) void {
    stdout.print("Warning: could not save language preference ({s}).\n", .{@errorName(err)}) catch {};
}

fn loadPersistedLanguage(allocator: std.mem.Allocator, path: []const u8) typist.Language {
    var file = std.fs.cwd().openFile(path, .{ .mode = .read_only }) catch {
        return .english;
    };
    defer file.close();

    const contents = file.readToEndAlloc(allocator, 64) catch {
        return .english;
    };
    defer allocator.free(contents);

    const trimmed = std.mem.trim(u8, contents, " \r\n\t");
    if (trimmed.len == 0) return .english;
    return App.parseLanguageToken(trimmed) orelse .english;
}

fn nowIso8601(allocator: std.mem.Allocator) ![]u8 {
    const ms_since_epoch = std.time.milliTimestamp();
    const seconds_part = @divTrunc(ms_since_epoch, std.time.ms_per_s);
    const millis_raw = @mod(ms_since_epoch, std.time.ms_per_s);
    const millis = if (millis_raw < 0) @as(u32, @intCast(millis_raw + std.time.ms_per_s)) else @as(u32, @intCast(millis_raw));

    const epoch_seconds = std.time.epoch.EpochSeconds{ .secs = @as(u64, @intCast(@max(seconds_part, 0))) };
    const epoch_day = epoch_seconds.getEpochDay();
    const year_day = epoch_day.calculateYearDay();
    const month_day = year_day.calculateMonthDay();
    const day_seconds = epoch_seconds.getDaySeconds();

    return std.fmt.allocPrint(allocator, "{d:0>4}-{d:0>2}-{d:0>2}T{d:0>2}:{d:0>2}:{d:0>2}.{d:0>3}Z", .{
        year_day.year,
        @as(u8, month_day.month.numeric()),
        @as(u8, month_day.day_index + 1),
        day_seconds.getHoursIntoDay(),
        day_seconds.getMinutesIntoHour(),
        day_seconds.getSecondsIntoMinute(),
        millis,
    });
}

pub fn main() !void {
    const allocator = std.heap.page_allocator;
    var args = try std.process.argsAlloc(allocator);
    defer std.process.argsFree(allocator, args);

    const empty_commands = [_][]const u8{};
    const command_slice: []const []const u8 = if (args.len > 1) args[1..] else empty_commands[0..];

    var app = try App.init(allocator, .{});
    defer app.deinit();
    try app.run(command_slice);
}
