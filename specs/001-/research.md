# Research Summary — Bilingual Typing Practice MVP

## Decision Log

### Stats storage path and permissions
- **Decision**: Persist JSON Lines history inside the user’s config directory (`$XDG_DATA_HOME/zig-typist` or platform equivalent) with restrictive file permissions.
- **Rationale**: Aligns with constitution requirement for durable, local telemetry while respecting user privacy and avoiding elevated privileges.
- **Alternatives Considered**:
  - Storing beside the binary (`./zig-typist.log`) — rejected due to portability and shared-machine risks.
  - Using `$HOME/Documents` — rejected; mixes app data with user documents and lacks predictable permissions.

### Accuracy calculation methodology
- **Decision**: Use gross accuracy (`correct characters ÷ total typed`) for on-screen feedback and persisted stats.
- **Rationale**: Simple to explain to learners, matches expectation of typing tutors, and avoids penalizing backspace corrections twice.
- **Alternatives Considered**:
  - Net accuracy (subtracting mistakes) — rejected for MVP because it complicates messaging and requires detailed mistake tracking.
  - Error-rate only reporting — rejected; users need a positive performance metric.

### History presentation
- **Decision**: Display history as a tabular TUI view with columns `date`, `lesson`, `language`, `gross accuracy`, `speed`.
- **Rationale**: Maximizes scanability in terminals, keeps parity with JSON Lines schema, and simplifies comparison across sessions.
- **Alternatives Considered**:
  - Narrative sentences — rejected; harder to parse and localize.
  - Aggregate summary only — rejected; learners explicitly requested per-session review.

### Reset workflow ergonomics
- **Decision**: Provide a `reset history` command that prompts for confirmation before deleting all entries.
- **Rationale**: Prevents accidental data loss while meeting constitution mandate for explicit reset flow.
- **Alternatives Considered**:
  - Silent deletion command — rejected due to data loss risk.
  - Manual file removal outside the app — rejected; violates UX focus and may leave stale cache state.

### Lesson asset format
- **Decision**: Store lessons as UTF-8 text files with metadata headers (`name`, `language`, `difficulty`, `char_count_override?`), grouped by language (`assets/lessons/en`, `assets/lessons/th`).
- **Rationale**: Enables deterministic loading, keeps Thai tone marks intact, and mirrors existing asset expectations.
- **Alternatives Considered**:
  - Embedding lessons in source code — rejected; harder to update and violates deterministic asset governance.
  - Binary formats — rejected for readability and version control diff noise.

## Open Questions

None. All specification clarifications resolved ahead of planning.
