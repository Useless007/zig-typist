# Tasks: Bilingual Typing Practice MVP

**Input**: Design documents from `/specs/001-/`
**Prerequisites**: plan.md (required), spec.md (required for user stories), research.md, data-model.md, contracts/

**Tests**: Integration and unit tests are required where noted to uphold Test-Driven Zig Modules principle.

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

## Format: `[ID] [P?] [Story] Description`
- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2, US3)
- Include exact file paths in descriptions

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Prepare bilingual assets and documentation prerequisites.

- [X] T001 Create bilingual lesson directories and placeholder guide in `assets/lessons/README.md` describing metadata headers.
- [X] T002 [P] Add `.gitkeep` placeholders for `assets/lessons/en/.gitkeep` and `assets/lessons/th/.gitkeep` to retain empty catalogs in version control.
- [X] T003 Document required terminal capabilities and Zig toolchain version in `README.md`.

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Core infrastructure that MUST be complete before ANY user story can be implemented.

**⚠️ CRITICAL**: No user story work can begin until this phase is complete.

- [X] T004 Create module façade exporting lesson, stats, practice, and tui helpers in `src/typist/mod.zig`.
- [X] T005 [P] Implement lesson loader with metadata parsing and validation in `src/typist/lessons.zig`.
- [X] T006 [P] Implement stats module skeleton with config-path resolution and JSON Lines writer stubs in `src/typist/stats.zig`.
- [X] T007 [P] Implement TUI helper skeleton (roster/table rendering, confirmation prompt) in `src/typist/tui.zig`.
- [X] T008 [P] Implement practice core (timing + gross accuracy computation) in `src/typist/practice.zig`.
- [X] T009 Update command dispatcher scaffolding in `src/main.zig` to integrate typist modules for `list`, `lang`, and `quit` commands.
- [X] T010 [P] Add shared test utilities (temp config dir, UTF-8 assertions) in `tests/util.zig`.
- [X] T011 Scaffold integration test harness with bilingual fixtures in `tests/main.zig`.

**Checkpoint**: Foundation ready - user story implementation can now begin in parallel.

---

## Phase 3: User Story 1 - Practice Thai Lesson (Priority: P1) 🎯 MVP

**Goal**: Enable Thai learners to practice a deterministic lesson, receive feedback, and persist stats locally.

**Independent Test**: Run `zig build run`, execute `lang th`, `start beginner-home-row-th`, and confirm CLI displays gross accuracy + CPM while appending a JSON Line entry.

### Tests for User Story 1

- [X] T012 [US1] Add integration test covering Thai lesson completion, stats append, and roster numbering in `tests/main.zig` (use temp config dir).
- [X] T013 [US1] Add unit test ensuring duplicate display names map to unique slugs in `src/typist/lessons.zig`.

### Implementation for User Story 1

- [X] T014 [P] [US1] Add initial Thai lesson asset with metadata at `assets/lessons/th/beginner-home-row-th.txt`.
- [X] T015 [US1] Complete roster rendering for Thai catalog in `src/typist/tui.zig` (include slug disambiguation for duplicate names).
- [X] T016 [US1] Implement lesson start flow wiring practice engine and stats append in `src/main.zig` and `src/typist/practice.zig`.
- [X] T017 [US1] Finalize JSON Lines writer with gross accuracy, CPM, duration fields in `src/typist/stats.zig` and ensure restrictive permissions.
- [X] T018 [US1] Update quickstart instructions with Thai workflow verification steps in `specs/001-/quickstart.md`.

**Checkpoint**: User Story 1 should be fully functional and testable independently.

---

## Phase 4: User Story 2 - Review Progress History (Priority: P2)

**Goal**: Present a tabular bilingual history view with filtering and a confirmation-gated reset command.

**Independent Test**: After multiple sessions, run `history th`, `history en`, and `reset history` to verify table output, filters, and confirmation prompt; ensure stats file truncates only after confirmation and emits warnings when persistence fails.

### Tests for User Story 2

- [X] T019 [US2] Add unit tests for stats filtering, reset confirmation, and read-only handling in `src/typist/stats.zig`.
- [X] T020 [US2] Add integration test covering history table rendering and reset flow in `tests/main.zig`.
- [X] T021 [US2] Add integration test simulating read-only stats directory that expects user warning in `tests/main.zig`.

### Implementation for User Story 2

- [X] T022 [US2] Implement history load & filter functions plus reset confirmation logic in `src/typist/stats.zig`.
- [X] T023 [P] [US2] Implement tabular history renderer (Date/Lesson/Lang/Accuracy/CPM) in `src/typist/tui.zig`.
- [X] T024 [US2] Extend `src/main.zig` with `history` and `reset history` commands, including confirmation prompt and error handling.
- [X] T025 [US2] Implement read-only stats directory detection and warning path in `src/typist/stats.zig` and `src/main.zig`.

**Checkpoint**: User Stories 1 AND 2 should both work independently.

---

## Phase 5: User Story 3 - Practice English Lesson (Priority: P3)

**Goal**: Provide English catalog parity so learners can switch languages, practice lessons, and record stats identically to Thai flow.

**Independent Test**: Run `lang en`, `list`, `start beginner-home-row-en`; confirm lesson output mirrors Thai experience and JSON Lines entries include `language: "english"`.

### Tests for User Story 3

- [X] T026 [US3] Add integration test verifying language switch, English lesson completion, and stats entry in `tests/main.zig`.

### Implementation for User Story 3

- [X] T027 [P] [US3] Add initial English lesson asset with metadata at `assets/lessons/en/beginner-home-row-en.txt`.
- [X] T028 [US3] Ensure `lang` command persists active language and reloads roster in `src/main.zig`.
- [X] T029 [US3] Verify roster parity by extending bilingual assertions in `src/typist/lessons.zig` tests.

**Checkpoint**: All user stories should now be independently functional.

---

## Phase N: Polish & Cross-Cutting Concerns

**Purpose**: Improvements that affect multiple user stories.

- [X] T030 Add structured logging hooks for lesson completion and history reset in `src/typist/stats.zig`.
- [X] T031 Update `README.md` and `specs/001-/quickstart.md` with final command list and verification checklist.
- [X] T032 Run `zig fmt src tests` and ensure `zig build test` + `zig build run` smoke checks pass; document results in `specs/001-/checklists/requirements.md` notes section.
- [X] T033 Review Thai lesson assets for UTF-8 combining mark issues and document validation script in `assets/README.md`.

---

## Phase P: Performance Validation

**Purpose**: Verify non-functional latency targets for lesson feedback and history retrieval.

- [X] T034 Instrument lesson completion to confirm feedback appears ≤5 seconds (e.g., timing asserts in `tests/main.zig` or benchmarking harness).
- [X] T035 Instrument history retrieval with ≥100 entries to ensure table renders ≤2 seconds (record findings in `tests/main.zig` or supporting benchmark).

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)** → **Foundational (Phase 2)** → User Stories (Phases 3–5) → **Polish** → **Performance Validation**.
- User stories are ordered by priority (US1 → US2 → US3). Later stories rely on foundational modules and shared stats functionality.

### User Story Dependencies

- **US1** depends on completion of Foundational phase.
- **US2** depends on US1 (history requires recorded sessions and stats persistence).
- **US3** depends on US1 (shared lesson engine) but can proceed in parallel with US2 after foundational work, provided stats features are stable.

### Parallel Opportunities

- Tasks marked `[P]` (e.g., T002, T005–T008, T010, T014, T023, T027) can proceed concurrently; additionally, after Foundational completion, Thai (US1) implementation can run in parallel with early history work (US2) if coordination on shared files is maintained.

### Implementation Strategy

- **MVP First**: Complete Phases 1–3 to deliver Thai practice with stats logging.
- **Incremental Delivery**: Layer in history review (Phase 4) followed by English parity (Phase 5).
- **Polish & Validation**: Address logging, documentation, formatting, UTF-8 validation, and non-functional performance targets once all stories pass functional tests.
