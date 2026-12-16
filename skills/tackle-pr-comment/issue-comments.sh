#!/usr/bin/env bash
#
# issue-comments.sh — Read issue comment counts and lists for /tackle-pr-comment.
#
# Usage:
#   issue-comments.sh <owner> <repo> <number> [--count | --paginate]
#   issue-comments.sh --help
#
#   --count     Print the number of comments on the issue.
#   --paginate  Print every page of comments as a JSON array of pages.
#
# The script sends a GET request to one fixed route of the GitHub API, with
# `gh api`. It accepts no caller-supplied flag, so it cannot send a mutation.
# The default mode prints one page of comments as a JSON array. The --count
# mode prints the comment count of the issue. The --paginate mode prints all
# pages of comments as one JSON array of page arrays.
#
# Exit codes:
#   0  — the count or the comment list is on stdout
#   1  — error (see stderr): I001 usage or invalid argument, I002 gh api failed
#        or gh is missing

set -euo pipefail

readonly ERR_USAGE="I001"
readonly ERR_GH="I002"

usage() {
  cat <<'EOF'
Usage: issue-comments.sh <owner> <repo> <number> [--count | --paginate]
       issue-comments.sh --help

  --count     Print the number of comments on the issue
  --paginate  Print every page of comments as a JSON array of pages
  --help      Show this help message
EOF
}

die() {
  echo "issue-comments $1 error: $2" >&2
  exit 1
}

count=0
paginate=0
args=()
while [ "$#" -gt 0 ]; do
  case "$1" in
    --help)
      usage
      exit 0
      ;;
    --count)
      [ "$count" -eq 0 ] || die "$ERR_USAGE" "--count is given more than once"
      count=1
      shift
      ;;
    --paginate)
      [ "$paginate" -eq 0 ] || die "$ERR_USAGE" "--paginate is given more than once"
      paginate=1
      shift
      ;;
    -*)
      die "$ERR_USAGE" "unknown flag '$1'"
      ;;
    *)
      args+=("$1")
      shift
      ;;
  esac
done

if [ "$count" -eq 1 ] && [ "$paginate" -eq 1 ]; then
  die "$ERR_USAGE" "--count and --paginate cannot be combined"
fi
[ "${#args[@]}" -eq 3 ] \
  || die "$ERR_USAGE" "usage: issue-comments.sh <owner> <repo> <number> [--count | --paginate]"

owner="${args[0]}"
repo="${args[1]}"
number="${args[2]}"

case "$owner" in
  '' | . | .. | *[!A-Za-z0-9._-]*) die "$ERR_USAGE" "invalid owner '$owner'" ;;
esac
case "$repo" in
  '' | . | .. | *[!A-Za-z0-9._-]*) die "$ERR_USAGE" "invalid repository '$repo'" ;;
esac
case "$number" in
  '' | *[!0-9]*) die "$ERR_USAGE" "invalid issue number '$number'" ;;
esac

command -v gh >/dev/null 2>&1 || die "$ERR_GH" "gh not found"

route="repos/$owner/$repo/issues/$number"
if [ "$count" -eq 1 ]; then
  out="$(gh api "$route" --jq '.comments')" || die "$ERR_GH" "gh api failed for $route"
elif [ "$paginate" -eq 1 ]; then
  out="$(gh api --paginate --slurp "$route/comments")" \
    || die "$ERR_GH" "gh api failed for $route/comments"
else
  out="$(gh api "$route/comments")" || die "$ERR_GH" "gh api failed for $route/comments"
fi
printf '%s\n' "$out"
