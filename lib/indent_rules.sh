# shellcheck shell=bash
# Shared rule table for the editorconfig checker and the test harness.

EDITOR_DEFAULTS_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEFAULT_OVERRIDE_FILE="${EDITOR_DEFAULTS_ROOT}/config/language-overrides.csv"

DEFAULT_INDENT_STYLE="space"
DEFAULT_INDENT_SIZE="4"

trim_field() {
  local value="$1"
  value="${value#"${value%%[![:space:]]*}"}"
  value="${value%"${value##*[![:space:]]}"}"
  printf '%s' "$value"
}

is_known_style() {
  case "$1" in
    space|tab) return 0 ;;
    *) return 1 ;;
  esac
}

# load_overrides [csv] -> glob<TAB>style<TAB>size<TAB>max_line_length
load_overrides() {
  local file="${1:-$DEFAULT_OVERRIDE_FILE}"
  local glob style size maxlen
  [ -f "$file" ] || return 1
  while IFS=, read -r glob style size maxlen || [ -n "$glob" ]; do
    glob="$(trim_field "$glob")"
    case "$glob" in
      ''|'#'*) continue ;;
    esac
    printf '%s\t%s\t%s\t%s\n' \
      "$glob" "$(trim_field "$style")" "$(trim_field "$size")" "$(trim_field "$maxlen")"
  done < "$file"
}

# lookup_glob <glob> [csv] -> style<TAB>size<TAB>max_line_length
lookup_glob() {
  local wanted="$1" file="${2:-$DEFAULT_OVERRIDE_FILE}"
  local glob style size maxlen
  while IFS=$'\t' read -r glob style size maxlen; do
    if [ "$glob" = "$wanted" ]; then
      printf '%s\t%s\t%s\n' "$style" "$size" "$maxlen"
      return 0
    fi
  done < <(load_overrides "$file")
  printf '%s\t%s\t\n' "$DEFAULT_INDENT_STYLE" "$DEFAULT_INDENT_SIZE"
  return 1
}

# validate_row <style> <size> <max_line_length>
validate_row() {
  local style="$1" size="$2" maxlen="$3"
  is_known_style "$style" || return 1
  case "$size" in
    ''|*[!0-9]*) return 1 ;;
  esac
  [ "$size" -ge 1 ] && [ "$size" -le 16 ] || return 1
  case "$maxlen" in
    '') return 0 ;;
    *[!0-9]*) return 1 ;;
  esac
  [ "$maxlen" -ge 40 ] && [ "$maxlen" -le 200 ] || return 1
  return 0
}
