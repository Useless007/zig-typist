# Feature Specification: Bilingual Typing Practice MVP

**Feature Branch**: `001-`  
**Created**: 2025-10-15  
**Status**: Draft  
**Input**: User description: "เราจะทำแอพสำหรับหัดพิมข้อความเอาไว้ฝึกพิมภาษาไทยและภาษาอังกฤษ มีการเก็บประวัติเอาไว้ เพื่อเอาไว้ดู หรือเอาไว้ ช่วยพัฒนาตัวเองภายหลัง"

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Practice Thai Lesson (Priority: P1)

A Thai-speaking learner launches the typing trainer, selects the Thai catalog, completes a lesson, and receives immediate performance feedback.

**Why this priority**: Practicing Thai typing is the primary motivation for adopting the trainer and delivers core value to local learners.

**Independent Test**: Start a session with the default Thai lesson, complete the exercise, and verify that accuracy and speed feedback appear alongside a saved history entry.

**Acceptance Scenarios**:

1. **Given** the learner chooses the Thai catalog, **When** they request the lesson list, **Then** the system presents Thai lessons with names, difficulty, and character counts.
2. **Given** the learner starts a Thai lesson, **When** they finish typing the prompt, **Then** the system displays their accuracy and speed and stores the session in the progress log.

---

### User Story 2 - Review Progress History (Priority: P2)

A learner opens the progress view to track past Thai and English sessions, compare performance trends, and decide which lesson to repeat.

**Why this priority**: Visible history motivates continued practice and lets learners measure improvement over time.

**Independent Test**: Access the history feature after completing multiple sessions and confirm that entries display language, lesson, accuracy, speed, and timestamps in chronological order.

**Acceptance Scenarios**:

1. **Given** the learner has at least one recorded session, **When** they open the progress history, **Then** the system lists sessions with language, lesson identifier, date, accuracy, and speed.
2. **Given** the learner reviews the log, **When** they filter by language, **Then** only sessions for the selected language appear.

---

### User Story 3 - Practice English Lesson (Priority: P3)

An English-language learner switches catalogs, completes an English lesson, and compares outcomes with prior Thai sessions.

**Why this priority**: Ensuring parity between Thai and English practice broadens the trainer’s appeal and validates bilingual positioning.

**Independent Test**: Switch to the English catalog, complete a lesson, and confirm that results mirror the Thai workflow, including stored stats and feedback.

**Acceptance Scenarios**:

1. **Given** the learner is in the Thai catalog, **When** they switch to the English catalog, **Then** the system confirms the change and displays English lesson options with equivalent metadata.
2. **Given** the learner completes an English lesson, **When** the session ends, **Then** the recorded stats include the correct language tag and appear in the shared history view.

---

### Edge Cases

- Learner exits mid-lesson; incomplete attempts must not corrupt stats or block future runs.
- Lesson text contains Thai combining characters; prompts must render legibly and accept correct keystrokes.
- Stats storage location is unavailable; the system must warn the learner and continue practice without data loss.
- Two lessons share the same display name; the roster must disambiguate with identifiers.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The trainer MUST present Thai and English lesson catalogs with lesson name, estimated difficulty, and character count for each entry.
- **FR-002**: Learners MUST be able to select their preferred language at any time without restarting the application.
- **FR-003**: Starting a lesson MUST load a deterministic prompt so repeated practice uses identical text for comparison.
- **FR-004**: Upon lesson completion, the system MUST display gross accuracy (correct characters ÷ total typed), characters-per-minute, and elapsed time before returning to the command prompt.
- **FR-005**: Each completed session MUST be appended to a persistent JSON Lines history containing timestamp, lesson identifier, language, gross accuracy, speed, and duration.
- **FR-006**: Learners MUST be able to review their session history in a tabular view (date, lesson, language, gross accuracy, speed) with filtering by language.
- **FR-007**: If the system cannot write to the history location, it MUST notify the learner and allow practice to continue without crashing.
- **FR-008**: The trainer MUST store history in the user’s config directory with restrictive permissions and operate entirely offline once lesson files are installed.
- **FR-009**: Learners MUST have access to a `reset history` command that confirms intent before clearing all stored sessions.

### Key Entities *(include if feature involves data)*

- **Lesson**: A curated typing prompt with fields for lesson identifier, display name, language, difficulty rating, and prompt text.
- **SessionEntry**: A persisted record of a completed lesson containing the learner identifier (implicit single-user), lesson identifier, language, timestamp, gross accuracy, characters-per-minute, and duration in seconds.
- **HistoryLog**: The ordered collection of `SessionEntry` items, stored as JSON Lines with restrictive filesystem permissions, exposed through a tabular history view (date, lesson, language, gross accuracy, speed), and reset via the confirmed `reset history` command.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: 95% of learners can start their first Thai lesson within 30 seconds of launching the trainer.
- **SC-002**: After finishing a lesson, performance feedback and history updates appear within 5 seconds.
- **SC-003**: Learners can retrieve at least the last 100 sessions (mixed Thai and English) without noticeable delay (<2 seconds to display).
- **SC-004**: At least 80% of surveyed learners report that the progress history helps them decide what to practice next.
- **SC-005**: No more than 1% of recorded sessions show mismatched language or lesson identifiers during acceptance testing.

## Assumptions

- Learners access the trainer via a keyboard-driven terminal that supports Thai and English character input.
- Lesson content for both languages will be curated and delivered before release.
- Only a single local learner profile is required for the MVP; multi-user support is out of scope.

## Dependencies

- Availability of Thai and English lesson files with validated Unicode content.
- Agreement on where progress history should be stored within the user’s environment.

## Non-Goals

- Real-time multiplayer competitions or shared leaderboards.
- Cloud synchronization of progress history.
- Mobile or graphical user interface versions of the trainer.

## Clarifications

### Session 2025-10-15

- Q: Which file format should the progress history use? → A: JSON Lines (recommended: structured entries, append-friendly)
- Q: How should the application protect the JSON Lines history on disk? → A: Store in the user’s config directory with restrictive permissions (recommended)
- Q: How should typing accuracy be calculated for feedback and history? → A: Gross accuracy: correct characters ÷ total characters typed
- Q: How should learners reset or clear their progress history? → A: Provide a `reset history` command that asks for confirmation before deleting all entries
- Q: How should the TUI present the progress history to learners? → A: Tabular view with columns (date, lesson, language, gross accuracy, speed)
