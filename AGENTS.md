# Repository Guidelines

## Project Structure & Module Organization
The project targets a Zig-based typing trainer; keep source layout predictable so build scripts stay minimal. Organize files following the canonical structure below (create folders as needed):
```text
zig-typist/
├── build.zig             # Build graph entry point
├── build.zig.zon         # Dependency manifest
├── src/
│   ├── main.zig          # Application entry module
│   └── typist/…          # Reusable components
├── tests/                # Integration and regression suites
└── assets/               # Keymaps, practice texts, or sample data
```
Keep platform-specific helpers in subfolders (e.g., `src/platform/linux.zig`) and include fixtures alongside the modules that consume them.

## Build, Test, and Development Commands
Use `zig build` to compile the default targets defined in `build.zig`. Run `zig build run` for the interactive CLI and `zig build test` to execute the aggregated test phase. During rapid prototyping, `zig test src/typist/lesson.zig` lets you scope to a single module. Format code with `zig fmt src tests` before submitting.

## Coding Style & Naming Conventions
Stick to Zig’s standard style: four-space indentation, one statement per line, and trailing commas in multiline lists. Use `snake_case` for functions and locals, `UpperCamelCase` for types, and reserve `all_caps` for compile-time constants that mirror environment variables. Split large modules into cohesive files under `src/typist/` and expose public APIs through thin `mod.zig` entry points. Always run `zig fmt` to enforce consistent formatting.

## Testing Guidelines
Favor self-contained `test "description"` blocks colocated with library code, promoting fast feedback via `zig build test`. Broader flows should live in `tests/` using helper utilities under `tests/util.zig`. Stub external resources through dependency injection instead of conditional compilation, and add regression tests whenever fixing bugs that reproduce with `zig test`.

## Commit & Pull Request Guidelines
The history is currently sparse, so adopt Conventional Commit prefixes (`feat:`, `fix:`, `docs:`) to keep messages machine-readable. Write bodies that call out impacted modules and mention related issues (`Closes #42`). Pull requests should summarize behavior changes, list manual verification steps, attach relevant screenshots or terminal captures, and request review from a maintainer before merging. Ensure CI (or at minimum `zig build test`) passes prior to requesting review.
