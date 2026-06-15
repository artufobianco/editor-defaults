#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

# shellcheck source=../lib/indent_rules.sh
. "${ROOT_DIR}/lib/indent_rules.sh"

passed=0
failed=0

assert_eq() {
  local expected="$1" actual="$2" label="$3"
  if [ "$expected" = "$actual" ]; then
    passed=$((passed + 1))
    printf 'ok   %s\n' "$label"
  else
    failed=$((failed + 1))
    printf 'FAIL %s\n  expected: %s\n  actual:   %s\n' "$label" "$expected" "$actual"
  fi
}

assert_fails() {
  local label="$1"
  shift
  if "$@" >/dev/null 2>&1; then
    failed=$((failed + 1))
    printf 'FAIL %s\n' "$label"
  else
    passed=$((passed + 1))
    printf 'ok   %s\n' "$label"
  fi
}

fixture_dir="$(mktemp -d)"
trap 'rm -rf "$fixture_dir"' EXIT

cat > "${fixture_dir}/overrides.csv" <<'CSV'
# glob,indent_style,indent_size,max_line_length
py,space,4,88
go,tab,4,
bad,spaces,4,
wide,space,32,
CSV

test_lookup_hit() {
  local row
  row="$(lookup_glob py "${fixture_dir}/overrides.csv")"
  assert_eq "$(printf 'space\t4\t88')" "$row" "lookup returns py row"
}

test_lookup_miss() {
  local row
  row="$(lookup_glob nope "${fixture_dir}/overrides.csv")" || true
  assert_eq "$(printf 'space\t4\t')" "$row" "unknown glob falls back to defaults"
}

test_validation() {
  assert_eq "0" "$(validate_row space 4 88; echo $?)" "valid row accepted"
  assert_fails "invalid style rejected" validate_row spaces 4 ""
  assert_fails "oversized indent rejected" validate_row space 32 ""
  assert_fails "short max line rejected" validate_row space 4 20
}

test_row_count() {
  local count
  count="$(load_overrides "${fixture_dir}/overrides.csv" | wc -l | tr -d ' ')"
  assert_eq "4" "$count" "comments and blank lines are skipped"
}

test_cli_list() {
  local out
  out="$("${ROOT_DIR}/bin/check-editorconfig.sh" --overrides "${fixture_dir}/overrides.csv" --list || true)"
  assert_eq "$(printf 'py\tspace\t4\t88\ngo\ttab\t4\t-')" "$out" "cli lists parsed rows"
}

test_cli_exit() {
  local status=0
  "${ROOT_DIR}/bin/check-editorconfig.sh" --overrides "${fixture_dir}/overrides.csv" >/dev/null 2>&1 || status=$?
  assert_eq "1" "$status" "cli reports invalid rows"
}

test_repo_clean() {
  local status=0
  "${ROOT_DIR}/bin/check-editorconfig.sh" --quiet >/dev/null 2>&1 || status=$?
  assert_eq "0" "$status" "shipped config has no warnings"
}

test_lookup_hit
test_lookup_miss
test_validation
test_row_count
test_cli_list
test_cli_exit
test_repo_clean

printf '\n%d passed, %d failed\n' "$passed" "$failed"
[ "$failed" -eq 0 ]
