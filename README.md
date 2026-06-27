# editor-defaults

Editor defaults for indentation, whitespace and line endings, with per-language
overrides kept in a CSV export so the rules can be reviewed like data.

## Context

Every editor ships different defaults. Without a shared baseline one machine writes
tabs into YAML while another trims the trailing spaces Markdown needs. This repo keeps
one `.editorconfig`, one override table, and a checker that keeps them in sync.

## Behaviour

- `.editorconfig` carries the global defaults: utf-8, lf, final newline, trimmed trailing whitespace, 4-space indent.
- `config/language-overrides.csv` holds per-language rows of `glob,indent_style,indent_size,max_line_length`.
- `lib/indent_rules.sh` parses and validates the CSV; unknown globs fall back to 4 spaces.
- `bin/check-editorconfig.sh` reports rows that are malformed or have no matching section.
- `--quiet` hides rows that already have a section, so only drift is printed.

## Usage

```sh
bin/check-editorconfig.sh --list
bin/check-editorconfig.sh --overrides config/language-overrides.csv --quiet
```

Sample output:

```
ok   py         style=space size=4 max=88
ok   go         style=tab size=4 max=-
warn md         style=space size=2 max=-
```

## Edge cases

- Blank lines and `#` comments in the CSV are skipped.
- `indent_style` must be `space` or `tab`; sizes outside 1..16 are rejected.
- `max_line_length` is optional; an empty field means "unset", not zero.
- Lookups are exact and case-sensitive: `py` and `Python` are different keys.
- A row without a matching section is a warning, not a failure.

## Caveats

- The checker validates the CSV, not how a given editor interprets `.editorconfig`.
- Nested `.editorconfig` files in subprojects are out of scope.
- No network access and no editor plugins are installed by any script here.

## Tests

```sh
bash tests/run_tests.sh
```
