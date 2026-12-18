#!/usr/bin/env bash
#
# make-patch.sh — Write the patch of one changed file, for a /commit-msg
# --patch scope.
#
# Usage:
#   make-patch.sh <file> <out>
#   make-patch.sh --help
#
#   <file>  The changed file, relative to the cwd, or absolute under the
#           repository root (the real path, as `git rev-parse
#           --show-toplevel` prints it). A tracked file
#           gives its change against HEAD; an untracked file gives a new-file
#           diff.
#   <out>   The patch file to write. It must not exist, or be empty (a
#           reservation of target-path.sh).
#
# The script sets each diff option that a git config can change, so the
# patch applies with `git apply --cached` and commit-scope.sh reads its file
# names, whatever the user's config sets:
#   --binary                         binary files apply
#   --no-textconv --no-ext-diff      the patch holds the real blob content
#   --no-color                       no escape codes (color.ui=always)
#   --src-prefix=a/ --dst-prefix=b/  the standard names (diff.noprefix,
#                                    diff.mnemonicPrefix)
#
# Exit codes:
#   0  — the patch is in <out>
#   1  — error (see stderr): Y001 usage or a file outside the repository, Y002 not in a git repository or no
#        HEAD commit, Y003 <out> exists and is not empty, Y004 <file> has no
#        change against HEAD, Y005 git diff failed

set -euo pipefail

readonly ERR_USAGE="Y001"
readonly ERR_REPO="Y002"
readonly ERR_OUT="Y003"
readonly ERR_NOCHANGE="Y004"
readonly ERR_DIFF="Y005"

usage() {
  cat <<'EOF'
Usage: make-patch.sh <file> <out>
       make-patch.sh --help

  <file>  The changed file (tracked or untracked)
  <out>   The patch file to write; it must not exist, or be empty
EOF
}

die() {
  echo "make-patch $1 error: $2" >&2
  exit 1
}

if [ "${1:-}" = "--help" ]; then
  usage
  exit 0
fi
if [ "$#" -ne 2 ] || [ -z "$1" ] || [ -z "$2" ]; then
  usage >&2
  die "$ERR_USAGE" "give exactly one <file> and one <out>"
fi
file="$1"
out="$2"

git rev-parse --verify --quiet HEAD >/dev/null 2>&1 \
  || die "$ERR_REPO" "the cwd is not in a git repository with a HEAD commit"
[ ! -s "$out" ] || die "$ERR_OUT" "patch file '$out' exists and is not empty"

# The diff runs from the repository root, so a new-file diff names the file
# from the root, as `git apply` from the root expects.
case "$out" in /*) ;; *) out="$PWD/$out" ;; esac
top="$(git rev-parse --show-toplevel)"
case "$file" in
  "$top"/*) file="${file#"$top"/}" ;;
  /*) die "$ERR_USAGE" "file '$file' is outside the repository '$top'" ;;
  *) file="$(git rev-parse --show-prefix)$file" ;;
esac
cd "$top"

opts=(--binary --no-textconv --no-ext-diff --no-color --src-prefix=a/ --dst-prefix=b/)
tmp="$(mktemp)"
trap 'rm -f "$tmp"' EXIT

rc=0
if git ls-files --error-unmatch -- ":(literal)$file" >/dev/null 2>&1; then
  git diff "${opts[@]}" HEAD -- ":(literal)$file" > "$tmp" || rc=$?
  [ "$rc" -eq 0 ] || die "$ERR_DIFF" "git diff failed on '$file'"
else
  [ -e "$file" ] || [ -L "$file" ] || die "$ERR_NOCHANGE" "file '$file' is not tracked and does not exist"
  # git diff --no-index exits 1 when the files differ, which is the case
  # for each new file. Any other status is an error.
  git diff "${opts[@]}" --no-index -- /dev/null "$file" > "$tmp" || rc=$?
  [ "$rc" -le 1 ] || die "$ERR_DIFF" "git diff failed on untracked file '$file'"
fi
[ -s "$tmp" ] || die "$ERR_NOCHANGE" "file '$file' has no change against HEAD"
cat "$tmp" > "$out"
