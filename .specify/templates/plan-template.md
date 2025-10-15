# Implementation Plan: [FEATURE]

**Branch**: `[###-feature-name]` | **Date**: [DATE] | **Spec**: [link]
**Input**: Feature specification from `/specs/[###-feature-name]/spec.md`

**Note**: This template is filled in by the `/speckit.plan` command. See `.codex/prompts/speckit.plan.md` for the execution workflow.

## Summary

[Extract from feature spec: primary requirement + technical approach from research]

## Technical Context

**Language/Version**: Zig 0.13.x  
**Primary Dependencies**: Zig standard library (no external packages unless added to `build.zig.zon`)  
**Storage**: Local filesystem (stats persisted under user config directory)  
**Testing**: `zig build test` (plus focused `zig test` invocations)  
**Target Platform**: Cross-platform terminal (ANSI-compatible)  
**Project Type**: Single TUI application  
**Performance Goals**: Command response ≤150ms; roster rendering stays O(n) with lessons  
**Constraints**: Offline-capable, bilingual (Thai + English), keyboard-only interaction, deterministic assets  
**Scale/Scope**: Single executable with reusable modules in `src/typist/`; dozens of lessons + stats tracking

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

- **Dual-Language Fidelity**: Document Thai + English parity for lessons, prompts, and CLI switches. Flag any language-limited scope.
- **Practice-First Terminal UX**: Describe how the plan keeps interactions keyboard-only, low-latency, and history-friendly.
- **Observable Progress Tracking**: Specify stat fields emitted, persistence format, and reset flow expectations.
- **Deterministic Lesson Assets**: List assets touched, how metadata is stored, and associated regression tests.
- **Test-Driven Zig Modules**: Outline test coverage (unit + integration) for both languages and stats persistence.

## Project Structure

### Documentation (feature)

```
specs/[###-feature]/
├── plan.md              # This file (/speckit.plan command output)
├── research.md          # Phase 0 output (/speckit.plan command)
├── data-model.md        # Phase 1 output (/speckit.plan command)
├── quickstart.md        # Phase 1 output (/speckit.plan command)
├── contracts/           # Phase 1 output (/speckit.plan command)
└── tasks.md             # Phase 2 output (/speckit.tasks command - NOT created by /speckit.plan)
```

### Source Code (repository root)

```
src/
├── main.zig             # Application entry point
└── typist/              # Reusable modules (lessons, stats, rendering helpers)
    ├── mod.zig
    ├── lessons.zig
    ├── stats.zig
    └── tui.zig

tests/
├── main.zig             # Integration + regression harness
└── util.zig             # Shared helpers

assets/
├── lessons/             # Thai + English lesson text files with metadata headers (add as needed)
└── stats/               # Generated progress snapshots tracked for schema docs
```

**Structure Decision**: Single Zig project with `src/` + `tests/` at root; bilingual lessons live in `assets/`, reusable logic resides in `src/typist/`.

## Complexity Tracking

*Fill ONLY if Constitution Check has violations that must be justified*

| Violation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|-------------------------------------|
| [e.g., 4th project] | [current need] | [why 3 projects insufficient] |
| [e.g., Repository pattern] | [specific problem] | [why direct DB access insufficient] |
