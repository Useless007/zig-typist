# Feature Specification: [FEATURE NAME]

**Feature Branch**: `[###-feature-name]`  
**Created**: [DATE]  
**Status**: Draft  
**Input**: User description: "$ARGUMENTS"

## User Scenarios & Testing *(mandatory)*

<!--
  IMPORTANT: User stories should be PRIORITIZED as user journeys ordered by importance.
  Each user story/journey must be INDEPENDENTLY TESTABLE - meaning if you implement just ONE of them,
  you should still have a viable MVP (Minimum Viable Product) that delivers value.
  
  Assign priorities (P1, P2, P3, etc.) to each story, where P1 is the most critical.
  Think of each story as a standalone slice of functionality that can be:
  - Developed independently
  - Tested independently
  - Deployed independently
  - Demonstrated to users independently
-->

### User Story 1 - [Brief Title] (Priority: P1)

[Describe this user journey in plain language]

**Why this priority**: [Explain the value and why it has this priority level, referencing how it advances bilingual typing practice]

**Independent Test**: [Describe how this can be tested independently - e.g., "Run `zig build run`, select Thai lesson 1, record stats file entry"]

**Acceptance Scenarios**:

1. **Given** [initial state], **When** [action], **Then** [expected outcome]
2. **Given** [initial state], **When** [action], **Then** [expected outcome]

---

### User Story 2 - [Brief Title] (Priority: P2)

[Describe this user journey in plain language]

**Why this priority**: [Explain the value and why it has this priority level]

**Independent Test**: [Describe how this can be tested independently]

**Acceptance Scenarios**:

1. **Given** [initial state], **When** [action], **Then** [expected outcome]

---

### User Story 3 - [Brief Title] (Priority: P3)

[Describe this user journey in plain language]

**Why this priority**: [Explain the value and why it has this priority level]

**Independent Test**: [Describe how this can be tested independently]

**Acceptance Scenarios**:

1. **Given** [initial state], **When** [action], **Then** [expected outcome]

---

[Add more user stories as needed, each with an assigned priority]

### Edge Cases

- Switching languages mid-lesson (`lang th` → `lang en`)?
- Lessons with multibyte Thai characters or combining tone marks?
- Stats directory missing or read-only at launch?
- Duplicate lesson names between Thai and English catalogs?

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: CLI MUST surface Thai and English lesson catalogs with equivalent metadata (`name`, `difficulty`, `char_count`).
- **FR-002**: Users MUST be able to switch active language via `lang <en|th>` without restarting the session.
- **FR-003**: `start` command MUST launch lessons by number or name using deterministic text from `assets/lessons/`.
- **FR-004**: Upon lesson completion, the trainer MUST persist stats (timestamp, lesson id, language, accuracy, chars/min, duration) to a human-readable log.
- **FR-005**: Stats persistence MUST respect `$XDG_DATA_HOME` (or platform analogue) and avoid data loss on partial writes.
- **FR-006**: TUI MUST provide immediate textual feedback for every command (success, error, or help).
- **FR-007**: Integration tests MUST cover complete lesson flow for both languages.
- **FR-008**: [NEEDS CLARIFICATION: Additional requirement?]

### Key Entities *(include if feature involves data)*

- **Lesson**: Immutable typing exercise sourced from assets; attributes include `name`, `language`, `difficulty`, `text`, and `character_count`.
- **SessionStat**: Persisted result from a completed lesson; includes `lesson_id`, `language`, `timestamp`, `accuracy`, `chars_per_minute`, and `duration_ms`.

## Success Criteria *(mandatory)*

<!--
  ACTION REQUIRED: Define measurable success criteria.
  These must be technology-agnostic and measurable.
-->

### Measurable Outcomes

- **SC-001**: Completing `zig build run` → `start <lesson>` generates a stats entry within 1 second of lesson completion.
- **SC-002**: Bilingual roster listing executes under 150 ms for 50 lessons per language on baseline hardware.
- **SC-003**: Automated integration tests cover both `lang en` and `lang th` flows with 100% pass rate.
- **SC-004**: No lesson triggers mismatched metadata between CLI roster and persisted stats.
