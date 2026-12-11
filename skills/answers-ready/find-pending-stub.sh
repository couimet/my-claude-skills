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
# The association is the grill's identity. /question-format defines it as the
# name of the grill's first wave, and ADR 007 defines that value, so the banner
# names the wave whose name is the identity. Two grills of one topic share a
# sequence key, and only the identity tells them apart.
#
# A stamped answered wave matches a stub in one of two ways. Its identity can
# equal the identity line the named wave carries, or the named wave's own name
# without its directory and extension can equal it. The second form is what
# makes a legacy stub verifiable: its banner names the unstamped first wave,
# and the answered wave's identity is that file's name. A file written before
# the identity line existed carries none, and the sequence still ties it: the
# directory and the name, with the working-file prefix and the -wave-N suffix
# removed. That fallback applies only when neither side carries an identity,
# because a stamped named wave proves the stub belongs to a newer grill.
#
# Usage: find-pending-stub.sh <answered-questions-file>
#
# Output (stdout), one absolute stub path per line:
#   nothing when no pending stub waits on this grill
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
# The scan root is the work folder the writer used, taken before the resolve, so
# a type directory that is a symlink does not move it. A whole-folder symlink
# resolves to the same place either way.
FOLDER="$(cd "$(dirname "$WRAPPED")" && pwd -P)" || die "F002" "cannot resolve the work folder of '$FILE'"

# _grill_id <path> — the identity line the first line of a wave file carries,
# or nothing when the file has none. The value is matched whole and never
# parsed, so the naming scheme stays /issue-context's business.
GRILL_RE='^<!-- grill: .+ -->[[:space:]]*$'
_grill_id() {
  local first
  first="$(head -n 1 "$1" 2>/dev/null)" || return 0
  [[ "$first" =~ $GRILL_RE ]] || return 0
  first="${first#<!-- grill: }"
  printf '%s' "${first%% -->*}"
}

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
want_gid="$(_grill_id "$FILE")"

while IFS= read -r candidate; do
  # An empty file is a target-path.sh reservation, not a document.
  [ -s "$candidate" ] || continue
  # A questions file holds the questions, never the banner that names them.
  [ "$(dirname "$candidate")" = "$QDIR" ] && continue

  # The stub's banner opens the document, so only the first line counts.
  first="$(head -n 1 "$candidate")"
  [ "${first:0:${#BANNER}}" = "$BANNER" ] || continue

  named="${first#"$BANNER"}"
  case "$named" in
    *"$BANNER_TAIL") named="${named%"$BANNER_TAIL"}" ;;
    *) continue ;;
  esac

  # An absolute path in the same directory, of the same grill. Resolve it,
  # because a work folder can sit behind a symlink and the banner holds the
  # path as target-path.sh printed it.
  [ "${named:0:1}" = "/" ] || continue
  named_dir="$(cd "$(dirname "$named")" 2>/dev/null && pwd -P)" || continue
  [ "$named_dir" = "$QDIR" ] || continue

  # The identity decides, and an identity that names a file verifies a stub
  # whose banner names that file even when the file carries no identity line.
  named_gid="$(_grill_id "$named")"
  if [ -n "$want_gid" ]; then
    named_stem="$(basename "$named")"
    named_stem="${named_stem%.*}"
    if [ "$named_gid" != "$want_gid" ] && [ "$named_stem" != "$want_gid" ]; then
      continue
    fi
  else
    # Neither side carries an identity. The sequence still ties them, but a
    # named wave that carries one proves the stub belongs to a newer grill.
    [ -z "$named_gid" ] || continue
    [ "$(_sequence "$named")" = "$want_seq" ] || continue
  fi

  printf '%s\n' "$candidate"
done < <(find "$FOLDER" -maxdepth 2 -type f 2>/dev/null | sort)
