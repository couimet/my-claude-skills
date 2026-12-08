#!/usr/bin/env bash
#
# find-pending-stub.sh — Name the pending working document that waits on a
# grill sequence's answers.
#
# A composite skill that gated its plan on a grill leaves a pending stub: a
# file whose first line is the banner "Production of this plan awaits answers
# to the questions in <absolute questions path>, which will affect the plan."
# The user answers a wave file, not the stub, so the wave path is the only
# input a caller holds. This script maps the answered wave to its stub.
#
# The association is the sequence. The stub's banner names one questions file,
# and the answered file can be any wave of that same sequence, so the directory
# and the name (with the working-file prefix and the -wave-N suffix removed)
# must both match. That is the sequence rule find-waves.sh already uses.
#
# Usage: find-pending-stub.sh <answered-questions-file>
#
# Output (stdout), one absolute stub path per line:
#   nothing when no pending stub waits on this sequence
#
# Exit codes:
#   0 — success (zero or more lines printed)
#   1 — error (see stderr for the specific error code)
#
# Error codes:
#   F001 — too many arguments
#   F002 — no argument, or the file is missing or unreadable

set -euo pipefail

die() {
  printf 'find-pending-stub %s error: %s\n' "$1" "$2" >&2
  exit 1
}

BANNER='Production of this plan awaits answers to the questions in '
BANNER_TAIL=', which will affect the plan.'

if [ "$#" -gt 1 ]; then
  die "F001" "expected one file path, got $#"
fi
if [ "$#" -eq 0 ]; then
  die "F002" "expected one file path, got none"
fi

FILE="$1"
if [ ! -f "$FILE" ] || [ ! -r "$FILE" ]; then
  die "F002" "'$FILE' is not a readable file"
fi

WRAPPED="$(dirname "$FILE")"
QDIR="$(cd "$WRAPPED" && pwd -P)" || die "F002" "cannot resolve the directory of '$FILE'"
FOLDER="$(dirname "$QDIR")"

# _sequence <path> — the filename with the working-file prefix, the -wave-N
# suffix, and the extension removed. Two files of one grill share it, whatever
# wave each one is.
_sequence() {
  local slug
  slug="$(basename "$1")"
  slug="${slug%.*}"
  if [[ "$slug" =~ ^[0-9]{8}-[0-9]{6}-[0-9]{3}-(.*)$ ]]; then
    slug="${BASH_REMATCH[1]}"
  fi
  if [[ "$slug" =~ ^(.*)-wave-[0-9]+$ ]]; then
    slug="${BASH_REMATCH[1]}"
  fi
  printf '%s' "$slug"
}

want_seq="$(_sequence "$FILE")"

while IFS= read -r candidate; do
  # An empty file is a target-path.sh reservation, not a document.
  [ -s "$candidate" ] || continue
  # A questions file holds the questions, never the banner that names them.
  [ "$(dirname "$candidate")" = "$QDIR" ] && continue

  # The stub's banner opens the document, so only the first line counts.
  first="$(head -n 1 "$candidate")"
  case "$first" in
    "$BANNER"*) ;;
    *) continue ;;
  esac

  named="${first#"$BANNER"}"
  case "$named" in
    *"$BANNER_TAIL") named="${named%"$BANNER_TAIL"}" ;;
    *) continue ;;
  esac

  # An absolute path in the same directory, of the same sequence. Resolve it,
  # because a work folder can sit behind a symlink and the banner holds the
  # path as target-path.sh printed it.
  case "$named" in
    /*) ;;
    *) continue ;;
  esac
  named_dir="$(cd "$(dirname "$named")" 2>/dev/null && pwd -P)" || continue
  [ "$named_dir" = "$QDIR" ] || continue
  [ "$(_sequence "$named")" = "$want_seq" ] || continue

  printf '%s\n' "$candidate"
done < <(find "$FOLDER" -maxdepth 2 -type f 2>/dev/null | sort)
