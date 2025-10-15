# Lesson Asset Format

Each lesson is a UTF-8 text file with a metadata header followed by a blank line and the prompt text. Headers use `key: value` pairs to simplify parsing.

```
name: Beginner Home Row (Thai)
slug: beginner-home-row-th
language: th
difficulty: beginner
char_count_override: 120
---
สวัสดีครับ ...
```

## Required fields
- `name`: Display title shown in the lesson roster.
- `slug`: Unique identifier per language; used with the `start` command.
- `language`: `en` or `th`.
- `difficulty`: `beginner`, `intermediate`, or `advanced`.

## Optional fields
- `char_count_override`: Override for computed character count when metadata should dictate roster values.
- `target_wpm`: Override for target speed; defaults come from lesson difficulty presets.

## Authoring guidelines
- Use Unix newlines and UTF-8 encoding; verify Thai tone marks render correctly.
- Keep prompts deterministic; no placeholders or randomness.
- Avoid trailing spaces and ensure the file ends with a newline for clean diffs.
- Normalize Thai text to NFC to avoid stray combining marks. You can validate files with:
  ```bash
  python3 - <<'PY'
  import unicodedata, pathlib, sys
  root = pathlib.Path("assets/lessons/th")
  bad = False
  for path in root.glob("*.txt"):
      text = path.read_text(encoding="utf-8")
      if text != unicodedata.normalize("NFC", text):
          print(f"{path} contains non-normalized codepoints")
          bad = True
  sys.exit(1 if bad else 0)
  PY
  ```
  The current Thai lessons (`beginner-home-row-th.txt`, `beginner-vowel-drill-th.txt`) have been reviewed with this check.

Place new lessons under `assets/lessons/<language>/` with the `.txt` extension so loaders can infer the locale.
