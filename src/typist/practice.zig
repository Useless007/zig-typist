const std = @import("std");

pub const Metrics = struct {
    total_codepoints: usize,
    correct_codepoints: usize,
    gross_accuracy: f32,
    characters_per_minute: f32,
    words_per_minute: f32,
    duration_ns: u64,
};

pub fn evaluate(expected: []const u8, attempt: []const u8, duration_ns: u64) !Metrics {
    var expected_view = std.unicode.Utf8View.init(expected) catch return error.InvalidUtf8Expected;
    var attempt_view = std.unicode.Utf8View.init(attempt) catch return error.InvalidUtf8Attempt;

    var expected_it = expected_view.iterator();
    var attempt_it = attempt_view.iterator();

    var correct: usize = 0;
    var total: usize = 0;
    while (true) {
        const exp_cp = expected_it.nextCodepoint();
        const att_cp = attempt_it.nextCodepoint();

        if (exp_cp == null and att_cp == null) break;
        const exp_val = exp_cp orelse 0;
        const att_val = att_cp orelse 1;
        if (exp_cp != null or att_cp != null) total += 1;
        if (exp_cp != null and att_cp != null and exp_val == att_val) {
            correct += 1;
        }
    }

    const accuracy = if (total == 0)
        1.0
    else
        @as(f32, @floatFromInt(correct)) / @as(f32, @floatFromInt(total));

    const total_codepoints = countCodepoints(attempt);
    const duration_minutes = durationToMinutes(duration_ns);
    const cpm = if (duration_minutes == 0.0)
        0.0
    else
        @as(f32, @floatFromInt(total_codepoints)) / duration_minutes;
    const wpm = cpm / 5.0;

    return .{
        .total_codepoints = total_codepoints,
        .correct_codepoints = correct,
        .gross_accuracy = accuracy,
        .characters_per_minute = cpm,
        .words_per_minute = wpm,
        .duration_ns = duration_ns,
    };
}

pub fn durationToMinutes(duration_ns: u64) f32 {
    if (duration_ns == 0) return 0.0;
    const seconds = @as(f64, @floatFromInt(duration_ns)) / @as(f64, @floatFromInt(std.time.ns_per_s));
    return @as(f32, @floatCast(seconds / 60.0));
}

fn countCodepoints(text: []const u8) usize {
    var view = std.unicode.Utf8View.init(text) catch return text.len;
    var it = view.iterator();
    var tally: usize = 0;
    while (it.nextCodepoint()) |_| tally += 1;
    return tally;
}

pub const Error = error{
    InvalidUtf8Expected,
    InvalidUtf8Attempt,
};
