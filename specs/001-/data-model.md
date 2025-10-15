# Data Model — Bilingual Typing Practice MVP

## Overview

The typing trainer operates locally with a minimal data model: lesson metadata drives practice sessions, while session history captures learner performance. All data remains on the learner’s machine.

## Entities

### Lesson
- **Identifier**: `slug` (string, unique within language catalog)
- **Attributes**:
  - `display_name` (string; shown in roster)
  - `language` (enum: `thai`, `english`)
  - `difficulty` (enum: `beginner`, `intermediate`, `advanced`)
  - `character_count` (uint; derived from prompt if metadata omitted)
  - `prompt` (string; UTF-8, deterministic text)
- **Validation**:
  - UTF-8 integrity check (reject invalid Thai combining sequences).
  - No duplicate `(language, slug)` pairs.
- **Relationships**:
  - Referenced by `SessionEntry.lesson_slug`.

### SessionEntry
- **Identifier**: `entry_id` (UUID v4 or timestamp + monotonic counter; persisted in JSON Line)
- **Attributes**:
  - `timestamp_iso` (string; ISO 8601 with timezone)
  - `lesson_slug` (string; foreign key to `Lesson.slug`)
  - `lesson_display_name` (string; cached for history display)
  - `language` (enum: `thai`, `english`)
  - `gross_accuracy` (float [0.0, 1.0])
  - `characters_per_minute` (float ≥ 0)
  - `duration_ms` (uint ≥ 0)
- **Validation**:
  - Accuracy within [0, 1]; CPM within realistic range (< 2000 configurable).
  - Duration must be ≥ elapsed typing time.
  - Lesson slug must exist in current lesson catalog when replaying history; log a warning if missing.
- **Relationships**:
  - Appended to `HistoryLog.entries` in chronological order.

### HistoryLog
- **Attributes**:
  - `entries` (list of `SessionEntry`, newest last)
  - `storage_path` (string; resolved config directory)
  - `file_permissions` (POSIX `0600` or platform equivalent)
- **Behavior**:
  - Append-only writes per session (single writer).
  - `reset()` empties the file after confirmation.
  - `filter_by_language(lang)` returns subset for TUI table.

## Derived Structures

### AccuracyMetrics
- `correct_count` (uint)
- `total_typed` (uint)
- `gross_accuracy` (float = `correct_count / total_typed`)
- `characters_per_minute` (float computed from `total_typed` and elapsed duration)

Used by `practice` module before persisting `SessionEntry`.

## Enumerations

- **Language**: `thai`, `english`
- **Difficulty**: `beginner`, `intermediate`, `advanced`

## Notes

- Roster rendering includes lesson slug/index to disambiguate duplicate display names.
- History is single-user; multi-profile support intentionally excluded.
- Future analytics (e.g., per-key accuracy) can extend `SessionEntry` with additional fields without breaking JSON Lines compatibility.
