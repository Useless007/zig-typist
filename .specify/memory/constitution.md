<!--
Sync Impact Report
Version change: N/A → 1.0.0
Modified principles: None
Added sections: Core Principles, Operational Constraints, Development Workflow, Governance
Removed sections: None
Templates requiring updates:
✅ .specify/templates/plan-template.md
✅ .specify/templates/spec-template.md
✅ .specify/templates/tasks-template.md
Follow-up TODOs: None
-->
# zig-typist Constitution

## Core Principles

### Dual-Language Fidelity
- Lessons, prompts, and help text MUST provide Thai and English variants or language-neutral phrasing so either locale can complete every flow.
- CLI commands MUST accept `en`/`th` toggles and keep parity between language rosters, difficulty tagging, and scoring inputs.
- Lesson content MUST preserve correct Thai segmentation and tone marks; any sanitization MUST be reviewed with a bilingual sample.

**Rationale**: Typing mastery hinges on equitable Thai and English support because the trainer's core promise is bilingual practice.

### Practice-First Terminal UX
- The TUI MUST remain fully keyboard-driven, support basic ANSI-only terminals, and render useful state within 150 ms of user input.
- Each command MUST return actionable feedback (success, error, or next step) and avoid clearing history needed for review.
- Commands that alter state (language switch, start, quit) MUST be idempotent or explicitly confirm side effects.

**Rationale**: Fast, predictable loops keep practice sessions uninterrupted and make the trainer accessible on any terminal.

### Observable Progress Tracking
- Every completed lesson MUST emit a stat record containing timestamp, language, lesson identifier, raw accuracy, speed (chars per minute), and completion duration.
- Stats MUST persist in a human-readable format (JSONL or CSV) under the user's config directory (`$XDG_DATA_HOME/zig-typist` or platform equivalent) without requiring elevated permissions.
- Deleting or mutating stats requires an explicit `reset` flow with confirmation to preserve historical progress.

**Rationale**: Learners improve by inspecting trends; durable telemetry enables that insight without manual bookkeeping.

### Deterministic Lesson Assets
- All lesson definitions under `assets/` MUST be version-controlled text files with explicit metadata (language, difficulty, length).
- Assets MUST avoid randomization at runtime; variations belong in additional lesson files so runs are reproducible for stats comparison.
- Any new lesson MUST include a paired regression test covering roster display and start-to-finish completion for its language.

**Rationale**: Deterministic content keeps stats comparable across sessions and simplifies automated validation.

### Test-Driven Zig Modules
- New features MUST land with Zig tests that fail before implementation and pass after, covering both English and Thai flows.
- `zig build test` MUST stay green; if flakiness appears, development halts until resolved.
- Command behavior and stat persistence MUST be exercised via integration tests under `tests/`.

**Rationale**: The TUI relies on strict terminal and file semantics; tests ensure regressions are caught before users experience them.

## Operational Constraints

- Source layout MUST follow `src/` and `tests/` structure outlined in `AGENTS.md`, with reusable components in `src/typist/`.
- `zig fmt` MUST run on `src` and `tests` before merging; unformatted code blocks merges.
- External dependencies MUST be declared in `build.zig.zon`; runtime network access for lessons is forbidden to guarantee offline practice.
- Lesson text for Thai MUST remain in UTF-8 files stored under `assets/` and validated through automated checks to prevent encoding regressions.

## Development Workflow

- Begin work by validating Constitution compliance; document any justified deviations in the plan's complexity table.
- Implement features by priority-aligned user stories, each delivering an independently testable practice slice.
- Before requesting review, run `zig build`, `zig build run` smoke test for both languages, and `zig build test`; include terminal capture of stats write-out where applicable.
- Reviews MUST confirm bilingual coverage, deterministic assets, and updated stats schemas when behavior changes.

## Governance

- This constitution supersedes conflicting guidance; amendments require maintainers to file a proposal documenting rationale, version impact, and migration steps.
- Version bumps follow semantic intent: MAJOR for principle reversals/removals, MINOR for new principles or workflow mandates, PATCH for clarifications.
- Ratified principles undergo quarterly compliance reviews; unresolved violations block feature plans until resolved or formally exempted.

**Version**: 1.0.0 | **Ratified**: 2025-10-15 | **Last Amended**: 2025-10-15
