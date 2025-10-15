---
description: "Task list template for feature implementation"
---

# Tasks: [FEATURE NAME]

**Input**: Design documents from `/specs/[###-feature-name]/`
**Prerequisites**: plan.md (required), spec.md (required for user stories), research.md, data-model.md, contracts/

**Tests**: The examples below include test tasks. Tests are OPTIONAL - only include them if explicitly requested in the feature specification.

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

## Format: `[ID] [P?] [Story] Description`
- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2, US3)
- Include exact file paths in descriptions

## Path Conventions
- **Single project**: `src/`, `tests/` at repository root
- **Web app**: `backend/src/`, `frontend/src/`
- **Mobile**: `api/src/`, `ios/src/` or `android/src/`
- Paths shown below assume single project - adjust based on plan.md structure

<!-- 
  ============================================================================
  IMPORTANT: The tasks below are SAMPLE TASKS for illustration purposes only.
  
  The /speckit.tasks command MUST replace these with actual tasks based on:
  - User stories from spec.md (with their priorities P1, P2, P3...)
  - Feature requirements from plan.md
  - Entities from data-model.md
  - Endpoints from contracts/
  
  Tasks MUST be organized by user story so each story can be:
  - Implemented independently
  - Tested independently
  - Delivered as an MVP increment
  
  DO NOT keep these sample tasks in the generated tasks.md file.
  ============================================================================
-->

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Project initialization and basic structure

- [ ] T001 Verify `zig fmt src tests` passes and add formatting check to CI
- [ ] T002 Document bilingual requirements and glossary in `assets/README.md`
- [ ] T003 [P] Establish `$XDG_DATA_HOME` stats directory handling in development notes

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Core infrastructure that MUST be complete before ANY user story can be implemented

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

Examples of foundational tasks (adjust based on your project):

- [ ] T004 Implement lesson loader in `src/typist/lessons.zig` consuming deterministic assets
- [ ] T005 [P] Implement stats store in `src/typist/stats.zig` with JSONL writer + reset guard
- [ ] T006 [P] Add bilingual language enum + helpers in `src/typist/mod.zig`
- [ ] T007 Wire baseline TUI command loop in `src/main.zig` covering `list`, `lang`, `start`, `quit`
- [ ] T008 Configure integration test harness in `tests/main.zig` to execute sample Thai + English lessons
- [ ] T009 Add UTF-8 validation for Thai assets in `tests/util.zig`

**Checkpoint**: Foundation ready - user story implementation can now begin in parallel

---

## Phase 3: User Story 1 - [Title] (Priority: P1) 🎯 MVP

**Goal**: [Brief description of what this story delivers, focusing on either Thai or English baseline flow]

**Independent Test**: [How to verify this story works on its own — e.g., run `zig build run`, complete `lang en` lesson #1, verify stats file entry]

### Tests for User Story 1 (OPTIONAL - only if tests requested) ⚠️

**NOTE: Write these tests FIRST, ensure they FAIL before implementation**

- [ ] T010 [P] [US1] Add roster contract test in `tests/main.zig` (bilingual assertions)
- [ ] T011 [P] [US1] Add focused lesson flow test in `tests/integration/us1_<name>.zig`

### Implementation for User Story 1

- [ ] T012 [P] [US1] Flesh out lesson metadata + text in `assets/lessons/en/<name>.txt`
- [ ] T013 [US1] Implement roster rendering for active language in `src/main.zig`
- [ ] T014 [US1] Persist completion stats via `typist.stats` with accuracy + chars/min calculations
- [ ] T015 [US1] Add integration test for baseline language in `tests/main.zig`
- [ ] T016 [US1] Document user instructions in `README` or story-specific quickstart
- [ ] T017 [US1] Validate command feedback strings in `src/typist/tui.zig`

**Checkpoint**: At this point, User Story 1 should be fully functional and testable independently

---

## Phase 4: User Story 2 - [Title] (Priority: P2)

**Goal**: [Brief description of what this story delivers, typically the second language or advanced stat view]

**Independent Test**: [How to verify this story works on its own — e.g., switch to Thai lessons, complete session, confirm stats append + CLI messaging]

### Tests for User Story 2 (OPTIONAL - only if tests requested) ⚠️

- [ ] T018 [P] [US2] Extend roster assertions in `tests/main.zig` for alternate language
- [ ] T019 [P] [US2] Integration test for Thai journey in `tests/integration/us2_<name>.zig`

### Implementation for User Story 2

- [ ] T020 [P] [US2] Author Thai lesson assets in `assets/lessons/th/`
- [ ] T021 [US2] Extend roster + difficulty labeling for alternate language
- [ ] T022 [US2] Guarantee stats persistence tags language correctly
- [ ] T023 [US2] Extend tests to cover alternate language path + UTF-8 assertions

**Checkpoint**: At this point, User Stories 1 AND 2 should both work independently

---

## Phase 5: User Story 3 - [Title] (Priority: P3)

**Goal**: [Brief description of what this story delivers — e.g., analytics view, reset flow, or lesson difficulty grouping]

**Independent Test**: [How to verify this story works on its own — e.g., run new command and inspect stats/log output]

### Tests for User Story 3 (OPTIONAL - only if tests requested) ⚠️

- [ ] T024 [P] [US3] Regression test for new command in `tests/main.zig`
- [ ] T025 [P] [US3] Integration test for advanced journey in `tests/integration/us3_<name>.zig`

### Implementation for User Story 3

- [ ] T026 [P] [US3] Implement advanced feature module in `src/typist/`
- [ ] T027 [US3] Update CLI command set in `src/main.zig`
- [ ] T028 [US3] Expand integration tests + add regression case for stats schema

**Checkpoint**: All user stories should now be independently functional

---

[Add more user story phases as needed, following the same pattern]

---

## Phase N: Polish & Cross-Cutting Concerns

**Purpose**: Improvements that affect multiple user stories

- [ ] TXXX [P] Documentation updates in docs/
- [ ] TXXX Code cleanup and refactoring
- [ ] TXXX Performance optimization across all stories
- [ ] TXXX [P] Additional unit tests (if requested) in tests/unit/
- [ ] TXXX Security hardening
- [ ] TXXX Run quickstart.md validation

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies - can start immediately
- **Foundational (Phase 2)**: Depends on Setup completion - BLOCKS all user stories
- **User Stories (Phase 3+)**: All depend on Foundational phase completion
  - User stories can then proceed in parallel (if staffed)
  - Or sequentially in priority order (P1 → P2 → P3)
- **Polish (Final Phase)**: Depends on all desired user stories being complete

### User Story Dependencies

- **User Story 1 (P1)**: Can start after Foundational (Phase 2) - No dependencies on other stories
- **User Story 2 (P2)**: Can start after Foundational (Phase 2) - May integrate with US1 but should be independently testable
- **User Story 3 (P3)**: Can start after Foundational (Phase 2) - May integrate with US1/US2 but should be independently testable

### Within Each User Story

- Tests (if included) MUST be written and FAIL before implementation
- Models before services
- Services before endpoints
- Core implementation before integration
- Story complete before moving to next priority

### Parallel Opportunities

- All Setup tasks marked [P] can run in parallel
- All Foundational tasks marked [P] can run in parallel (within Phase 2)
- Once Foundational phase completes, all user stories can start in parallel (if team capacity allows)
- All tests for a user story marked [P] can run in parallel
- Models within a story marked [P] can run in parallel
- Different user stories can be worked on in parallel by different team members

---

## Parallel Example: User Story 1

```bash
# Launch all tests for User Story 1 together (if tests requested):
zig test tests/main.zig --test-filter US1
zig test tests/integration/us1_<name>.zig

# Launch related implementation in parallel:
Task: "Implement roster rendering in src/main.zig"
Task: "Persist stats in src/typist/stats.zig"
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup
2. Complete Phase 2: Foundational (CRITICAL - blocks all stories)
3. Complete Phase 3: User Story 1
4. **STOP and VALIDATE**: Test User Story 1 independently
5. Deploy/demo if ready

### Incremental Delivery

1. Complete Setup + Foundational → Foundation ready
2. Add User Story 1 → Test independently → Deploy/Demo (MVP!)
3. Add User Story 2 → Test independently → Deploy/Demo
4. Add User Story 3 → Test independently → Deploy/Demo
5. Each story adds value without breaking previous stories

### Parallel Team Strategy

With multiple developers:

1. Team completes Setup + Foundational together
2. Once Foundational is done:
   - Developer A: User Story 1
   - Developer B: User Story 2
   - Developer C: User Story 3
3. Stories complete and integrate independently

---

## Notes

- [P] tasks = different files, no dependencies
- [Story] label maps task to specific user story for traceability
- Each user story should be independently completable and testable, covering both Thai and English where applicable
- Verify tests fail before implementing
- Commit after each task or logical group
- Stop at any checkpoint to validate story independently
- Avoid: vague tasks, same file conflicts, cross-story dependencies that break independence
