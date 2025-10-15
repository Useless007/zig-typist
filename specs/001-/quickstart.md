# Quickstart — Bilingual Typing Practice MVP

## Prerequisites

- Zig 0.13.x toolchain installed and available on PATH.
- UTF-8 capable terminal that can display Thai characters (e.g., iTerm2, GNOME Terminal).
- Git repository cloned with subdirectories `assets/`, `src/`, and `tests/` present.

## Setup Steps

1. Ensure dependencies are downloaded:
   ```bash
   zig build
   ```
2. Populate lesson assets:
   - Thai lessons under `assets/lessons/th/` (sample: `beginner-home-row-th.txt`, `beginner-vowel-drill-th.txt`)
   - English lessons under `assets/lessons/en/` (sample: `beginner-home-row-en.txt`)
   Each file should include metadata headers (name, difficulty, etc.) followed by the prompt text.
3. Confirm stats directory permissions:
   ```bash
   mkdir -p "${XDG_DATA_HOME:-$HOME/.local/share}/zig-typist"
   chmod 700 "${XDG_DATA_HOME:-$HOME/.local/share}/zig-typist"
   ```

## Running the Trainer

```bash
zig build run
```

Available commands in the TUI:
- `list` — show lessons for the active language
- `lang en|th` — switch catalogs
- `start <slug|number>` — begin a lesson
- `history [lang]` — view tabular stats (optionally filter by language)
- `reset history` — clear stats after confirmation
- `help` — list commands
- `quit` — exit the trainer

Non-interactive environments (e.g., CI shells) may not keep stdin open. In that case you can script commands directly:

```bash
zig build run -- "list" "history th"
```

The active language preference persists to the config directory; scripted runs such as

```bash
zig build run -- "lang th" "quit"
```

will reopen in Thai mode the next time the trainer starts.

## Testing

Run the full suite:
```bash
zig build test
```

Focused testing (examples):
- Lesson parsing: `zig test src/typist/lessons.zig`
- Stats persistence: `zig test src/typist/stats.zig`
- Integration flow: `zig test tests/main.zig`

## Verification Checklist

- Launch trainer and complete one Thai and one English lesson; confirm stats file grows with JSON Lines entries.
- For Thai flow specifically, run `lang th`, `list`, then `start beginner-home-row-th`; confirm the roster numbers lessons sequentially and the CLI reports gross accuracy plus CPM.
- Run `history` to ensure tabular output shows date, lesson, language, gross accuracy, and speed.
- Execute `reset history`, confirm prompt, and verify stats file is cleared.
- Switch to Thai with `lang th`, quit, relaunch the trainer, and confirm the prompt displays `[th]` before interacting.
- Inspect standard log output after completing a lesson or resetting history; structured JSON messages (`event":"lesson_complete"`, `event":"history_reset"`) should appear.
- Re-run `zig build test` to ensure regressions were not introduced.
