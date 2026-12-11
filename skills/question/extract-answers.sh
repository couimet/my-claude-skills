#!/usr/bin/env bash
#
# extract-answers.sh — Read a /question wave file without reading it into a
# model's context, and write the two machine values a wave carries.
#
# A wave file runs to several thousand tokens while its answers run to a few
# dozen. A script's source never enters the model's context, only its stdout,
# so the filtering this performs costs nothing.
#
# The same argument holds for the two values the writer must supply exactly:
# the next wave number, and the grill identity line. A model that derives
# either one can produce a plausible wrong value, and a wrong identity defeats
# the sequence fallback that a missing one still uses. Both live here so the
# writer passes a path and reads one line, and never builds the value itself.
#
# Usage: extract-answers.sh <wave-file>
#        extract-answers.sh --next-number [<previous-wave>]
#        extract-answers.sh --stamp <wave-file> [--from <previous-wave>]
#
# Output (stdout), read mode:
#   ACKNOWLEDGED: <n> of <total>
#   UNANSWERED: <space-separated answer ids still carrying [RECOMMENDED]>
#   HELD: <n>, then one indented line per held question
#   RETIRED: <n>, then one indented line per retired question
#   A001: <letter> | <text of the option that letter names>
#   A002: <letter>, <letter> | <option text> ; <option text>
#     <the rest of the answer line after the letters, indented>
#     <further lines of a multi-line answer, indented, printed whole>
#
# Output (stdout), --next-number:
#   the wave number to embed in the next path, one more than the -wave-N suffix
#   of <previous-wave>, or 1 with no argument or with a name that has none.
#
# Output (stdout), --stamp: nothing. The first line of <wave-file> becomes the
#   identity line that /question-format defines, followed by a blank line. The
#   value is the one the first line of <previous-wave> carries when --from is
#   given and that file opens with an identity line. Otherwise, with --from, it
#   is the name of <previous-wave> without its directory and extension, because
#   that wave opens the grill its resume continues. With no --from, it is the
#   name of <wave-file> without its directory and extension. A file that
#   already opens with an identity line keeps it, so a repeated call changes
#   nothing, and the value stays opaque: this script writes it and no reader
#   parses it.
#
# The letters are a run of bare A-E tokens at the start of the answer line,
# split by commas, spaces, or both. The rest of the line loses one leading `;`,
# or one `.` that a space or the line end follows, and the spaces after it. It
# prints on its own line, so no text is lost.
# An answer line with no letter prints whole on the answer line.
#
# Exit codes:
#   0 — success
#   1 — error (see stderr for the specific error code)
#
# Error codes:
#   X001 — wrong number of arguments
#   X002 — file does not exist or is not readable
#   X003 — file is empty
#   X004 — an answer opener has no closer
#   X005 — a closer has no matching opener
#   X006 — a closer's id does not match the opener it closes
#   X007 — the file contains no answers and no retired entries
#   X008 — two or more letters are followed by text that does not start with
#          `;`, so the text can be a further choice or a reason
#   X009 — a mode call is malformed: one mode per call, and a flag needs a value
#
# A terminal wave holds only retired entries and no answers. It is valid: it
# reports ACKNOWLEDGED: 0 of 0 with RETIRED above zero, which marks the grill
# as complete.

set -euo pipefail

PREFIX='<!-- grill: '
TAIL=' -->'
ID_RE='^<!-- grill: .+ -->[[:space:]]*$'

usage() {
  cat <<'EOF'
Usage: extract-answers.sh <wave-file>
       extract-answers.sh --next-number [<previous-wave>]
       extract-answers.sh --stamp <wave-file> [--from <previous-wave>]

  wave-file   Absolute path to a /question-format questions file
  --next-number  print the wave number to embed in the next path
  --stamp        write the grill identity line as the first line of <wave-file>
  --from         the wave a resume continues, whose identity the stamp copies
EOF
}

die() {
  printf 'extract-answers %s error: %s\n' "$1" "$2" >&2
  exit 1
}

# _identity <file> — the value the first line of <file> carries, or nothing
# when that line is not an identity line. Only the first line counts.
_identity() {
  local first
  first="$(head -n 1 "$1" 2>/dev/null)" || {
    printf ''
    return 0
  }
  [[ "$first" =~ $ID_RE ]] || {
    printf ''
    return 0
  }
  first="${first#"$PREFIX"}"
  printf '%s' "${first%"$TAIL"}"
}

mode=""
FILE=""
prev=""

while [ "$#" -gt 0 ]; do
  case "$1" in
    --next-number)
      [ -z "$mode" ] || die "X009" "one mode per call, got '$mode' and '$1'"
      mode="next"
      shift
      if [ -n "${1:-}" ] && [[ "${1:-}" != -* ]]; then
        FILE="$1"
        shift
      fi
      ;;
    --stamp)
      [ -z "$mode" ] || die "X009" "one mode per call, got '$mode' and '$1'"
      mode="stamp"
      shift
      [ "$#" -ge 1 ] || die "X009" "--stamp requires a wave file path"
      case "$1" in
        -*) die "X009" "--stamp requires a wave file path, got '$1'" ;;
      esac
      FILE="$1"
      shift
      ;;
    --from)
      [ "$#" -ge 2 ] || die "X009" "--from requires a previous wave file path"
      prev="$2"
      shift 2
      ;;
    *)
      [ -z "$mode" ] || die "X009" "unexpected argument '$1'"
      [ -z "$FILE" ] || die "X001" "expected exactly one argument, got two"
      FILE="$1"
      shift
      ;;
  esac
done

if [ "$mode" = "next" ]; then
  number=1
  if [ -n "$FILE" ]; then
    [ -r "$FILE" ] || die "X002" "cannot read '$FILE'"
    base="$(basename "$FILE")"
    base="${base%.*}"
    if [[ "$base" =~ -wave-([0-9]+)$ ]]; then
      # 10# forces base 10, because a wave number never carries octal digits.
      number=$((10#${BASH_REMATCH[1]} + 1))
    fi
  fi
  printf '%s\n' "$number"
  exit 0
fi

if [ "$mode" = "stamp" ]; then
  [ -r "$FILE" ] || die "X002" "cannot read '$FILE'"
  # A file that already opens with an identity line keeps it.
  [ -z "$(_identity "$FILE")" ] || exit 0

  value=""
  if [ -n "$prev" ]; then
    [ -r "$prev" ] || die "X002" "cannot read '$prev'"
    value="$(_identity "$prev")"
    # A resume from an unstamped wave: that wave opens the grill, so its own
    # name is the identity ADR 007 defines, and the answer this resume
    # carries stays the one a pending stub can verify.
    if [ -z "$value" ]; then
      value="$(basename "$prev")"
      value="${value%.*}"
    fi
  fi
  if [ -z "$value" ]; then
    value="$(basename "$FILE")"
    value="${value%.*}"
  fi

  # The write goes through a file beside the wave, then back over it, so the
  # wave keeps its inode and permissions and a failed read never empties it.
  tmp="$(mktemp "${FILE}.XXXXXX" 2>/dev/null)" \
    || die "X002" "cannot write beside '$FILE'"
  trap 'rm -f "$tmp"' EXIT
  printf '%s%s%s\n\n' "$PREFIX" "$value" "$TAIL" > "$tmp"
  cat "$FILE" >> "$tmp"
  cat "$tmp" > "$FILE"
  exit 0
fi

if [ -z "$FILE" ]; then
  usage >&2
  die "X001" "expected exactly one argument, got none"
fi

[ -r "$FILE" ] || die "X002" "cannot read '$FILE'"
[ -s "$FILE" ] || die "X003" "'$FILE' is empty"

awk '
# kcov-exclude-start
function flush_answer(   i, n, l, letters, marked, body, rest, text, line) {
  if (open_id == "") return
  marked = (opener ~ /\[RECOMMENDED\]/)
  body = opener
  sub(/\[RECOMMENDED\][[:space:]]*/, "", body)
  # The letters are a run of bare A-E tokens at the start of the opener line,
  # split by commas, spaces, or both. A `.` or a `;` ends the run.
  n = 0; letters = ""; rest = body
  sub(/^[[:space:]]+/, "", rest)
  while (match(rest, /^[A-E]([[:space:]]|[;,.]|$)/)) {
    n++; l[n] = substr(rest, 1, 1)
    letters = letters (n > 1 ? ", " : "") l[n]
    rest = substr(rest, 2)
    match(rest, /^[[:space:],]*/)
    rest = substr(rest, RLENGTH + 1)
  }
  # Two or more letters followed by text can be a further choice or the start
  # of a reason. Only a `;` tells them apart, so anything else stops here.
  if (n > 1 && rest ~ /[^[:space:];,.]/ && rest !~ /^;/) {
    printf "extract-answers X008 error: answer A%s names several letters and then text with no \";\"; end the letters with \";\", as in \"A%s: %s; <reason>\"\n", open_id, open_id, letters > "/dev/stderr"
    bad = 1; exit 1
  }
  # Remove one separator only, so a reason such as `.env is required` keeps its
  # leading `.`.
  sub(/^(;|\.([[:space:]]|$))[[:space:]]*/, "", rest)
  total++
  if (marked) {
    unack = unack (unack == "" ? "" : " ") "A" open_id
    line = sprintf("A%s: [RECOMMENDED] %s", open_id, (n == 0 ? body : letters))
  } else {
    ack++
    line = sprintf("A%s: %s", open_id, (n == 0 ? body : letters))
  }
  # The option texts print only when every letter names one, so a text never
  # sits beside the wrong letter.
  text = ""
  for (i = 1; i <= n; i++) {
    if (!((open_id l[i]) in opt)) { text = ""; break }
    text = text (i > 1 ? " ; " : "") opt[open_id l[i]]
  }
  if (text != "") line = line " | " text
  nout++; out[nout] = line
  if (n > 0 && rest != "") { nout++; out[nout] = "  " rest }
  for (i = 1; i <= nbody; i++) { nout++; out[nout] = "  " bodyline[i] }
  open_id = ""; nbody = 0
}

/^## Q[0-9][0-9][0-9]:/ {
  match($0, /Q[0-9][0-9][0-9]/)
  curq = substr($0, RSTART + 1, 3)
  next
}

# Option label lines, only outside an open answer region.
open_id == "" && /^[A-E]\) / {
  letter = substr($0, 1, 1)
  text = substr($0, 4)
  p = index(text, " - ")
  if (p > 0) text = substr(text, 1, p - 1)
  if (length(text) > 120) text = substr(text, 1, 117) "..."
  opt[curq letter] = text
  next
}

/^A[0-9][0-9][0-9]:/ {
  if (open_id != "") {
    printf "extract-answers X004 error: answer A%s has no </A%s> closer\n", open_id, open_id > "/dev/stderr"
    bad = 1; exit 1
  }
  open_id = substr($0, 2, 3)
  opener = substr($0, 6)
  nbody = 0
  next
}

/^<\/A[0-9][0-9][0-9]>[[:space:]]*$/ {
  cid = substr($0, 4, 3)
  if (open_id == "") {
    printf "extract-answers X005 error: closer </A%s> has no opener\n", cid > "/dev/stderr"
    bad = 1; exit 1
  }
  if (cid != open_id) {
    printf "extract-answers X006 error: answer A%s is closed by </A%s>\n", open_id, cid > "/dev/stderr"
    bad = 1; exit 1
  }
  flush_answer()
  next
}

open_id != "" {
  if ($0 ~ /[^[:space:]]/) { nbody++; bodyline[nbody] = $0 }
  next
}

/^Held:/  { section = "held";    next }
/^Retired:/ { section = "retired"; next }

/^- / {
  # The held list is what a resume works from: it names every question still
  # waiting and the answers it waits on. A count alone cannot drive that, so
  # the text is carried through. Held lists run to a few short lines, which
  # costs nothing against the file this script exists to avoid reading.
  if (section == "held") { held++; heldline[held] = $0 }
  else if (section == "retired") { retired++; retiredline[retired] = $0 }
  next
}

END {
  if (bad) exit 1
  if (open_id != "") {
    printf "extract-answers X004 error: answer A%s has no </A%s> closer\n", open_id, open_id > "/dev/stderr"
    exit 1
  }
  if (total == 0 && retired == 0) {
    printf "extract-answers X007 error: no answers and no retired entries found\n" > "/dev/stderr"
    exit 1
  }
  printf "ACKNOWLEDGED: %d of %d\n", ack, total
  if (unack != "") printf "UNANSWERED: %s\n", unack
  printf "HELD: %d\n", held
  for (i = 1; i <= held; i++) printf "  %s\n", heldline[i]
  printf "RETIRED: %d\n", retired
  for (i = 1; i <= retired; i++) printf "  %s\n", retiredline[i]
  for (i = 1; i <= nout; i++) print out[i]
}
# kcov-exclude-end
' "$FILE"
