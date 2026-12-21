#!/usr/bin/env bash
#
# commit-scope.sh — Print the effective diff of a commit scope, or its scope
# record, for /commit-msg.
#
# Usage:
#   commit-scope.sh [--record] [--path <path>]... [--patch <file>]...
#   commit-scope.sh --help
#
#   --path    A whole path of the scope: a file or a directory, relative to
#             the repository root, or absolute. Repeatable.
#   --patch   A patch file that holds the hunks of the scope in a shared
#             file. Relative to the repository root, or absolute. Repeatable.
#   --record  Print the scope record, not the diff.
#
# A scope needs one flag or more. The script runs from the root of the
# repository of its cwd, so a relative path means the same file for each
# session and for /commit-plan.
#
# The effective diff (stdout, default mode), in this order:
#   1. `git diff HEAD -- <each path>`: the staged and the unstaged changes of
#      the paths, so the commit is HEAD plus the scope.
#   2. Each untracked file under a path (`git ls-files --others
#      --exclude-standard`), as a new-file diff. `git diff HEAD` does not
#      show an untracked file.
#   3. Each patch file, from its first `diff --git` line. The lines above it
#      are comments, as for `git apply`, and do not print.
#
# The scope record (stdout, --record): one line for each flag, in the order
# of the flags, with each path as the caller gave it:
#
#   # scope: path <path>
#   # scope: blob <hash> <file>
#
# <hash> is `git hash-object --no-filters <file>` when the record prints.
# /commit-plan holds the message when the patch file no longer has that hash,
# so a patch that changes after the message is never staged under it. The
# hash holds no space, so the file name after it can hold spaces. /commit-plan
# still reads the older `# scope: patch <file>` line, which has no hash.
#
# /commit-msg writes these lines at the top of the message file, and
# /commit-plan reads them. `git -c core.commentChar='#' commit --cleanup=strip`
# removes them, whatever the repository sets as its comment character.
#
# Both modes check the scope first, and print nothing when a check fails:
#   - each path has a change against HEAD, or an untracked file under it;
#   - each path is a literal file or directory: no glob character (* ? [)
#     and no leading ':' (git pathspec magic);
#   - each patch file exists, holds a `diff --git` line, and each of its
#     sections names its files (see patch-names.sh);
#   - no file is in a path and also in a patch file (a file that a patch
#     section names is a changed file of a path).
#
# Exit codes:
#   0  — the diff or the record is on stdout
#   1  — error (see stderr): J001 usage, J002 not in a git repository or no
#        HEAD commit, J003 a path with no change, outside the repository, or
#        not literal, or an untracked file that cannot be read, has a newline
#        in its name, or cannot be diffed,
#        J004 a patch file that is missing, holds no diff, has a section
#        with no readable file name, or cannot be hashed, J005 a file in a path and in a patch file

set -euo pipefail

readonly ERR_USAGE="J001"
readonly ERR_REPO="J002"
readonly ERR_PATH="J003"
readonly ERR_PATCH="J004"
readonly ERR_OVERLAP="J005"

_self_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091 # sourced sibling; lint-sh runs shellcheck without -x
source "$_self_dir/patch-names.sh"

usage() {
  cat <<'EOF'
Usage: commit-scope.sh [--record] [--path <path>]... [--patch <file>]...
       commit-scope.sh --help

  --path    A whole path of the scope, repeatable
  --patch   A patch file with the hunks of the scope, repeatable
  --record  Print the scope record (# scope: lines), not the diff
  --help    Show this help message
EOF
}

die() {
  echo "commit-scope $1 error: $2" >&2
  exit 1
}

record=0
kinds=()
values=()
while [ "$#" -gt 0 ]; do
  case "$1" in
    --help)
      usage
      exit 0
      ;;
    --record)
      record=1
      shift
      ;;
    --path | --patch)
      [ "$#" -ge 2 ] && [ -n "$2" ] || die "$ERR_USAGE" "$1 needs a value"
      kinds+=("${1#--}")
      values+=("$2")
      shift 2
      ;;
    *)
      usage >&2
      die "$ERR_USAGE" "unknown argument '$1'"
      ;;
  esac
done
[ "${#kinds[@]}" -gt 0 ] || die "$ERR_USAGE" "a scope needs one --path or --patch flag or more"

top="$(git rev-parse --show-toplevel 2>/dev/null)" \
  || die "$ERR_REPO" "the cwd is not in a git repository"
cd "$top"
git rev-parse --verify --quiet HEAD >/dev/null \
  || die "$ERR_REPO" "the repository has no HEAD commit, so a scope has no base"

# NUL-delimited name records live in a file: a shell variable cannot hold a NUL
# byte, and the loops read the file directly, so kcov sees each loop body run.
# kcov never marks a line that only closes a redirect, such as `done < file`
# or `} > file`, although the block above it runs. Each such line carries a
# kcov-exclude-line marker.
names_file="$(mktemp)"
trap 'rm -f "$names_file"' EXIT

paths=()
patches=()
for i in "${!kinds[@]}"; do
  if [ "${kinds[$i]}" = "path" ]; then
    paths+=("${values[$i]}")
  else
    patches+=("${values[$i]}")
  fi
done

# --- Check each path ---
for p in ${paths[@]+"${paths[@]}"}; do
  # git reads a path as a pathspec: a glob matches many files, and a leading
  # ':' is pathspec magic. A scope names one literal file or directory.
  case "$p" in
    *[*?[]*) die "$ERR_PATH" "path '$p' has a glob character (* ? [); pass a literal file or directory" ;;
    :*) die "$ERR_PATH" "path '$p' starts with ':', which git reads as pathspec magic; pass a literal file or directory" ;;
  esac
  rc=0
  git diff HEAD --quiet -- "$p" 2>/dev/null || rc=$?
  [ "$rc" -le 1 ] || die "$ERR_PATH" "path '$p' is outside the repository"
  git ls-files --others --exclude-standard --full-name -z -- "$p" > "$names_file"
  while IFS= read -r -d '' new_file; do
    case "$new_file" in
      *$'\n'*) die "$ERR_PATH" "an untracked file name holds a newline; the scope cannot print it" ;;
    esac
  done < "$names_file" # kcov-exclude-line
  [ "$rc" -eq 1 ] && continue
  [ -s "$names_file" ] && continue
  die "$ERR_PATH" "path '$p' has no change against HEAD"
done

# --- Check each patch file ---
for f in ${patches[@]+"${patches[@]}"}; do
  [ -f "$f" ] || die "$ERR_PATCH" "patch file '$f' does not exist"
  grep -q '^diff --git ' "$f" || die "$ERR_PATCH" "patch file '$f' holds no 'diff --git' section"
  patch_names "$f" >/dev/null \
    || die "$ERR_PATCH" "patch file '$f' has a section whose file name the script cannot read"
done

# --- Check that no file is in a path and in a patch ---
# The loops read a here-string, not a process substitution: kcov marks the
# `done < <(...)` line of a loop as missed even when the loop runs.
if [ "${#paths[@]}" -gt 0 ] && [ "${#patches[@]}" -gt 0 ]; then
  {
    git diff HEAD --name-only -z -- "${paths[@]}"
    git ls-files --others --exclude-standard --full-name -z -- "${paths[@]}"
  } > "$names_file" # kcov-exclude-line
  for f in "${patches[@]}"; do
    while IFS= read -r target; do
      [ -n "$target" ] || continue
      if grep -Fqxz -- "$target" "$names_file"; then
        die "$ERR_OVERLAP" "file '$target' is in a --path and in patch file '$f'"
      fi
    done <<<"$(patch_names "$f")"
  done
fi

# --- Output ---
if [ "$record" -eq 1 ]; then
  # Hash each patch before the first line prints, so a patch that goes away
  # after its check gives J004 and no record, not a record with no hash.
  hashes=()
  for i in "${!kinds[@]}"; do
    hashes[i]=""
    [ "${kinds[$i]}" = "patch" ] || continue
    hashes[i]="$(git hash-object --no-filters -- "${values[$i]}" 2>/dev/null)" \
      || die "$ERR_PATCH" "patch file '${values[$i]}' cannot be hashed"
  done
  for i in "${!kinds[@]}"; do
    if [ "${kinds[$i]}" = "patch" ]; then
      printf '# scope: blob %s %s\n' "${hashes[$i]}" "${values[$i]}"
    else
      printf '# scope: %s %s\n' "${kinds[$i]}" "${values[$i]}"
    fi
  done
  exit 0
fi

if [ "${#paths[@]}" -gt 0 ]; then
  git diff HEAD -- "${paths[@]}"
  git ls-files --others --exclude-standard --full-name -z -- "${paths[@]}" > "$names_file"
  while IFS= read -r -d '' new_file; do
    [ -L "$new_file" ] || [ -r "$new_file" ] || die "$ERR_PATH" "untracked file '$new_file' cannot be read"
    rc=0
    # git diff --no-index exits 1 when the files differ, which is the case
    # for each new file. Any other status is an error.
    git diff --no-index -- /dev/null "$new_file" || rc=$?
    [ "$rc" -le 1 ] || die "$ERR_PATH" "git diff failed on untracked file '$new_file'"
  done < "$names_file" # kcov-exclude-line
fi
for f in ${patches[@]+"${patches[@]}"}; do
  sed -n '/^diff --git /,$p' "$f"
done
