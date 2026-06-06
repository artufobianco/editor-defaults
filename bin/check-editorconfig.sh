#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

# shellcheck source=../lib/indent_rules.sh
. "${ROOT_DIR}/lib/indent_rules.sh"

EDITORCONFIG="${ROOT_DIR}/.editorconfig"
OVERRIDES="${DEFAULT_OVERRIDE_FILE}"
LIST_ONLY=0
QUIET=0

usage() {
  cat <<'EOF'
usage: check-editorconfig.sh [options]

  --editorconfig PATH   file to inspect (default: ./.editorconfig)
  --overrides PATH      override table (default: ./config/language-overrides.csv)
  --list                print the parsed table and exit
  --quiet               hide rows that already have a section
  -h, --help            show this help

exit codes: 0 clean, 1 invalid rows, 2 usage or missing input
EOF
}

parse_args() {
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --editorconfig)
        [ "$#" -ge 2 ] || return 2
        EDITORCONFIG="$2"
        shift 2
        ;;
      --overrides)
        [ "$#" -ge 2 ] || return 2
        OVERRIDES="$2"
        shift 2
        ;;
      --list) LIST_ONLY=1; shift ;;
      --quiet) QUIET=1; shift ;;
      -h|--help) usage; exit 0 ;;
      *)
        printf 'unknown option: %s\n' "$1" >&2
        return 2
        ;;
    esac
  done
  return 0
}

section_present() {
  local glob="$1"
  grep -Fq "[*.$glob]" "$EDITORCONFIG" && return 0
  grep -Fq "[$glob]" "$EDITORCONFIG"
}

main() {
  local failures=0
  local glob style size maxlen status
  if [ ! -f "$EDITORCONFIG" ]; then
    printf 'missing editorconfig: %s\n' "$EDITORCONFIG" >&2
    return 2
  fi
  if [ ! -f "$OVERRIDES" ]; then
    printf 'missing overrides: %s\n' "$OVERRIDES" >&2
    return 2
  fi
  while IFS=$'\t' read -r glob style size maxlen; do
    if ! validate_row "$style" "$size" "$maxlen"; then
      printf 'err  %-10s style=%s size=%s max=%s\n' "$glob" "$style" "$size" "${maxlen:--}"
      failures=$((failures + 1))
      continue
    fi
    if [ "$LIST_ONLY" -eq 1 ]; then
      printf '%s\t%s\t%s\t%s\n' "$glob" "$style" "$size" "${maxlen:--}"
      continue
    fi
    status="ok"
    section_present "$glob" || status="warn"
    if [ "$QUIET" -eq 1 ] && [ "$status" = "ok" ]; then
      continue
    fi
    printf '%-4s %-10s style=%s size=%s max=%s\n' "$status" "$glob" "$style" "$size" "${maxlen:--}"
  done < <(load_overrides "$OVERRIDES")
  if [ "$failures" -gt 0 ]; then
    printf '%d invalid row(s)\n' "$failures" >&2
    return 1
  fi
  return 0
}

parse_args "$@" || exit $?
main
