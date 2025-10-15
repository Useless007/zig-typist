# TUI Command Contracts — Bilingual Typing Practice MVP

## Overview

The trainer exposes a keyboard-only command interface. Each command returns a textual response on success or failure and may mutate application state.

## Command Reference

### `list`
- **Input**: `list`
- **Preconditions**: Lessons loaded for active language.
- **Behavior**: Outputs numbered roster with columns `index`, `name`, `difficulty`, `char_count`, `language label`.
- **Errors**:
  - No lessons in catalog → `No lessons available for the current selection.`

### `lang <code>`
- **Input**: `lang en` or `lang th`
- **Preconditions**: Lessons for target language exist.
- **Behavior**: Sets `active_language`, acknowledges switch, then prints roster.
- **Errors**:
  - Unsupported code → `Unknown language option: <code>. Use 'en' or 'th'.`

### `start <slug|number>`
- **Input**: `start lesson-name` or `start 2`
- **Preconditions**:
  - Selected lesson exists in active catalog.
  - Stats subsystem ready (history file writable).
- **Behavior**:
  1. Displays prompt instructions.
  2. Captures user input until completion.
  3. Computes gross accuracy, characters-per-minute, duration.
  4. Appends JSON Line to history.
  5. Renders recap with metrics.
- **Errors**:
  - Unknown lesson → `Cannot find lesson '<target>' for <language>.`
  - Stats write failure → Warn user but allow practice to continue (`Warning: could not persist stats; see logs.`).

### `history [lang]`
- **Input**: `history` or `history en|th`
- **Preconditions**: History file readable (may be empty).
- **Behavior**:
  - Loads JSON Lines entries.
  - Applies optional language filter.
  - Displays table with headers `Date`, `Lesson`, `Lang`, `Accuracy`, `CPM`.
- **Errors**:
  - No entries → `No recorded sessions yet.`

### `reset history`
- **Input**: `reset history`
- **Preconditions**: History file exists.
- **Behavior**:
  1. Prompt `Are you sure? Type 'yes' to confirm:`
  2. On confirmation, truncate history file and report success.
  3. On any other input, cancel operation.
- **Errors**:
  - Write failure → `Unable to clear history; please check file permissions.`

### `help`
- **Input**: `help`
- **Behavior**: Shows command summary.

### `quit` / `exit`
- **Input**: `quit` or `exit`
- **Behavior**: Terminates session with farewell message.

## State Diagram (Textual)

```
[Idle]
  | start -> load lesson -> [InLesson] --complete--> persist stats -> [Idle]
  | history -> render table -> [Idle]
  | reset history -> (confirm) -> truncate -> [Idle]
  | lang -> switch catalog -> [Idle]
  | quit -> exit process
```

## Logging & Telemetry Signals

- Successful lesson completion: log structured event `{"event":"lesson_complete", "lesson":slug, "language":lang, "accuracy":value}` to stdout (debug mode) for traceability.
- Reset confirmation: log `{ "event":"history_reset" }` after success.
- Stats write failure: emit stderr message with errno.

## Error Handling Principles

- Non-fatal errors (missing lesson, permission issues) MUST NOT crash; return to prompt.
- Use human-readable Thai/English-neutral messaging.
- Maintain consistent capitalization and punctuation for automated tests.
