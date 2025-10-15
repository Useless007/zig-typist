const lessons_mod = @import("lessons.zig");
const practice_mod = @import("practice.zig");
const stats_mod = @import("stats.zig");
const tui_mod = @import("tui.zig");

pub const lessons = lessons_mod;
pub const practice = practice_mod;
pub const stats = stats_mod;
pub const tui = tui_mod;

pub const Language = lessons_mod.Language;
pub const Difficulty = lessons_mod.Difficulty;
pub const Lesson = lessons_mod.Lesson;
pub const Catalog = lessons_mod.Catalog;
pub const languageLabel = lessons_mod.languageLabel;
pub const languageCode = lessons_mod.languageCode;
pub const difficultyLabel = lessons_mod.difficultyLabel;
pub const loadCatalog = lessons_mod.loadCatalog;
