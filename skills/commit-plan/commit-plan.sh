#!/usr/bin/env bash
#
# commit-plan.sh — Print one commit line for each pending /commit-msg message
# of the live sessions in this working tree, in order. It never stages and
# never commits.
#
# Usage:
#   commit-plan.sh [--exclude <path>]...
#   commit-plan.sh --help
#
#   --exclude  A path that no line stages, relative to the repository root,
#              or absolute. Repeatable. A commit-plan-hook gives these.
#
# The sessions. The script reads `claude agents --json` (the live rows) and
# the session files of session-file.sh. A row is in the plan when its cwd is
# in this working tree: `git rev-parse --show-toplevel` from the cwd gives
# the root of this tree, so a nested worktree is out. The folder of a row is
# the one of the newest session file (by written_at) of its sessionId, else of
# its job: a file whose job_session_id, or whose session_id when it has no
# job_session_id, starts with the 8-character job id of the row. A row with
# no session file gets the folder of the working tree: the one that
# get-issue-folder-path.sh prints with no session, which is the folder of the
# CLAUDE_WORK_FOLDER marker, else of the branch. Each such row has the same
# folder. A row with no folder at all is listed as `skipped:`, with no line.
#
# The state of a row. The session that runs this script counts as idle: its
# CLAUDE_CODE_SESSION_ID, or the job of $CLAUDE_JOB_DIR/state.json. Each
# other row whose status is not idle is listed as `held: <status>` (busy,
# waiting, or `no status`), because its files can hold a half-done change.
# An idle row whose folder is also the folder of such a row is listed as
# `held: shared with a busy session`, so no message of that folder is in the
# plan.
#
# The messages. Each *.txt file in <folder>/commit-msgs/ of an idle session.
# The scope of a message is its leading `# scope: path <path>` and
# `# scope: blob <hash> <file>` lines (commit-scope.sh writes them), and the
# older `# scope: patch <file>` line, which has no hash. A relative
# path or patch file is relative to the repository root. A file with no
# scope line is counted on one `unscoped:` line for each folder. The state of
# each scope entry:
#   path   pending when `git diff HEAD` or an untracked file shows a change
#          under it; committed when not.
#   patch  pending when it applies to the tree of HEAD; committed when it
#          applies there in reverse; stale when neither, or when it is
#          missing.
#   blob   as patch, and changed when `git hash-object --no-filters` of the
#          file is not <hash>; stale when <hash> is not 40 or 64 hex digits.
# A message is in the plan when each entry is pending. With each entry
# committed it is skipped with no line. With a stale entry it is listed as
# `held: stale`. With a changed entry it is listed as `held: changed`. With
# some entries committed and some pending, it is listed
# as `held: partial`, with the committed entries.
#
# The newest message wins. One folder has one writer, so two pending messages
# of one folder that take the same path are two versions of one message. The
# plan takes the newer one (by modification time, then by path), and lists
# the older one as `held: superseded`. A newer message that is held (stale,
# changed, partial, or excluded) also supersedes an older one, by its entries
# that are not committed. Only a proven overlap supersedes: a patch file name
# that the script cannot read proves none. A held patch that is missing,
# whose hash is not hex, or whose bytes do not have the hash of its blob
# entry proves none either, because it is not the patch that the message
# names. A path entry of that message still proves an overlap.
#
# The exclusions. An --exclude path drops each path entry at or under it, and
# each patch whose files are all at or under it. Each drop is listed as
# `excluded:`. A message with no entry left gets no line. When an --exclude
# path with a change is under a path entry, or a patch has files both under
# and outside it, no line can leave it out: the message is listed as
# `held: excluded`, with no line. A patch file name that the script cannot
# read counts as outside each --exclude path.
#
# The checks, in order. Each one stops the plan with no line:
#   U005  two messages of two folders take the same path, or a path of one
#         message holds a file of a patch of the other (each name is
#         listed). A patch file name that the script cannot read counts as
#         under each path of another message, also of the same folder. So
#         does each file of a held patch that proves no overlap. A held
#         message counts against a message with a line: one of another
#         folder always, and a newer one of the same folder when the overlap
#         is not proven.
#   U007  the index differs from HEAD, so the first commit would also take
#         the staged changes.
#   U006  a line does not apply after the lines before it. The script runs
#         the full plan in a temporary index, made from HEAD, so the real
#         index does not change. The error names the message whose patch
#         fails, and the earlier message that changed the same file.
#
# The order. By the modification time of each message file, oldest first,
# then by path.
#
# Output (stdout):
#   Plan for <root>: <N> commits
#   ! git add -- '<path>'... && git -C '<root>' apply --cached '<patch>'... && git -c core.commentChar='#' commit --cleanup=strip -F '<message>'
#   ...
#   Not in the plan:
#   held: busy <name> (<session id>)
#   ...
# Each path in a line is absolute, and `git -C '<root>'` runs each
# `git apply` from the root, so the line runs from any directory of the
# working tree. A `git apply` from a subdirectory skips the files outside it.
# The `-c core.commentChar='#'` makes git strip the `# scope:` lines whatever
# comment character the repository sets. A line has the `git add` part only
# when the message has a path, and the `git apply --cached` part only when it
# has a patch. Each patch with a hash gets a test first,
# `[ "$(git hash-object --no-filters -- '<patch>')" = '<hash>' ]`, so a patch
# that changes after the plan stops the line. The "Not in the plan:" block prints only when it has an item.
#
# Exit codes:
#   0  — the plan is on stdout, possibly with no commit
#   1  — error (see stderr): U001 usage, U002 not in a git repository or no
#        HEAD commit, U003 jq missing, U004 `claude agents --json` failed,
#        U005 two scopes overlap, U006 a line does not apply, U007 staged
#        changes in the index

set -euo pipefail

readonly ERR_USAGE="U001"
readonly ERR_REPO="U002"
readonly ERR_NO_JQ="U003"
readonly ERR_AGENTS="U004"
readonly ERR_OVERLAP="U005"
readonly ERR_APPLY="U006"
readonly ERR_INDEX="U007"

usage() {
  cat <<'EOF'
Usage: commit-plan.sh [--exclude <path>]...
       commit-plan.sh --help

  --exclude  A path that no line stages, repeatable
  --help     Show this help message
EOF
}

die() {
  echo "commit-plan $1 error: $2" >&2
  exit 1
}

_self_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091 # sourced sibling; lint-sh runs shellcheck without -x
source "$_self_dir/../issue-context/issue-settings.sh"
# shellcheck disable=SC1091 # sourced sibling; lint-sh runs shellcheck without -x
source "$_self_dir/../issue-context/session-file.sh"
# shellcheck disable=SC1091 # sourced sibling; lint-sh runs shellcheck without -x
source "$_self_dir/../commit-msg/patch-names.sh"

excludes=()
while [ "$#" -gt 0 ]; do
  case "$1" in
    --help)
      usage
      exit 0
      ;;
    --exclude)
      [ "$#" -ge 2 ] && [ -n "$2" ] || die "$ERR_USAGE" "--exclude needs a value"
      excludes+=("$2")
      shift 2
      ;;
    *)
      usage >&2
      die "$ERR_USAGE" "unknown argument '$1'"
      ;;
  esac
done

top="$(git rev-parse --show-toplevel 2>/dev/null)" \
  || die "$ERR_REPO" "the cwd is not in a git repository"
top="$(cd "$top" && pwd -P)"
cd "$top"
git rev-parse --verify --quiet HEAD >/dev/null \
  || die "$ERR_REPO" "the repository has no HEAD commit"
command -v jq >/dev/null 2>&1 \
  || die "$ERR_NO_JQ" "jq not found; it is required to read the session files and the claude agents list"

if ! live="$(claude agents --json 2>/dev/null)" \
  || ! printf '%s' "$live" | jq -e 'type == "array"' >/dev/null 2>&1; then
  die "$ERR_AGENTS" "claude agents --json failed, so the live sessions are unknown"
fi

owners="$(_issue_context_session_owners)" || owners=""
self_id="${CLAUDE_CODE_SESSION_ID:-}"
self_first=""
_issue_context_job_first_id self_first || self_first=""

notes=()

# rel <path> — print <path> relative to the repository root, with no leading
# ./ and no trailing /. An absolute path outside the root prints as it is.
rel() {
  local p="$1"
  case "$p" in
    "$top") p="." ;;
    "$top"/*) p="${p#"$top"/}" ;;
  esac
  while [ "${p#./}" != "$p" ]; do p="${p#./}"; done
  while [ "${p%/}" != "$p" ] && [ "$p" != "/" ]; do p="${p%/}"; done
  [ -n "$p" ] || p="."
  printf '%s\n' "$p"
}

# abs <path> — print <path> as an absolute path, relative to the root.
abs() {
  local r
  case "$1" in
    /*) printf '%s\n' "$1" ;;
    *)
      r="$(rel "$1")"
      if [ "$r" = "." ]; then printf '%s\n' "$top"; else printf '%s/%s\n' "$top" "$r"; fi
      ;;
  esac
}

# under <a> <b> — 0 when the relative path <a> is <b> or is under it.
under() {
  [ "$2" = "." ] || [ "$1" = "$2" ] || [ "${1#"$2"/}" != "$1" ]
}

# quote <text> — print <text> in single quotes for a shell line.
quote() {
  printf "'%s'" "${1//\'/\'\\\'\'}"
}

# hash_ok <kind> <hash> — 0 unless a blob entry has a hash that is not 40
# or 64 lowercase hex digits. The printed line holds the hash, so no other
# text can reach the shell of the user.
hash_ok() {
  [ "$1" = "blob" ] || return 0
  case "$2" in "" | *[!0-9a-f]*) return 1 ;; esac
  [ "${#2}" -eq 40 ] || [ "${#2}" -eq 64 ]
}

# patch_files <patch> — print the files of a patch, one per line, relative
# to the root. A section with no readable name prints nothing. Use it only
# where a missing name is safe; U005 calls patch_names for its status.
patch_files() {
  patch_names "$1" || true
}

# has <item> [<list>...] — 0 when <item> is one of <list>.
has() {
  local item="$1" x
  shift
  for x in "$@"; do [ "$x" != "$item" ] || return 0; done
  return 1
}

# folder_of <session id> <job id> — print the folder of the newest session
# file of the session, else of its job. Prints nothing with no file.
folder_of() {
  local sid="$1" job="$2" row f_sid f_first f_written f_folder best_sid="" best_job=""
  while IFS= read -r row; do
    [ -n "$row" ] || continue
    f_sid="${row%%$'\t'*}"
    row="${row#*$'\t'}"
    f_first="${row%%$'\t'*}"
    row="${row#*$'\t'}"
    f_written="${row%%$'\t'*}"
    f_folder="${row#*$'\t'}"
    if [ "$f_sid" = "$sid" ]; then
      [[ -n "$best_sid" && ! "$f_written" > "${best_sid%%$'\t'*}" ]] || best_sid="$f_written"$'\t'"$f_folder"
    elif [ -n "$job" ] && { [ "${f_first:0:8}" = "$job" ] || { [ -z "$f_first" ] && [ "${f_sid:0:8}" = "$job" ]; }; }; then
      [[ -n "$best_job" && ! "$f_written" > "${best_job%%$'\t'*}" ]] || best_job="$f_written"$'\t'"$f_folder"
    fi
  done <<OWNERS
$owners
OWNERS
  if [ -n "$best_sid" ]; then
    printf '%s\n' "${best_sid#*$'\t'}"
  elif [ -n "$best_job" ]; then
    printf '%s\n' "${best_job#*$'\t'}"
  fi
}

# tree_folder — print the folder of a session of this working tree that has
# no session file. The resolver runs with no session identity, so the session
# tier of the session that runs this script does not answer for another row.
# The script computes the folder one time. A resolver failure prints nothing.
tree_folder_done=0
tree_folder_value=""
tree_folder() {
  if [ "$tree_folder_done" -eq 0 ]; then
    tree_folder_value="$(env -u CLAUDE_CODE_SESSION_ID -u CLAUDE_JOB_DIR "$_self_dir/../issue-context/get-issue-folder-path.sh" 2>/dev/null)" || tree_folder_value=""
    if [ -d "$tree_folder_value" ]; then
      tree_folder_value="$(cd "$tree_folder_value" && pwd -P)"
    fi
    tree_folder_done=1
  fi
  printf '%s\n' "$tree_folder_value"
}

# --- The sessions ---
# One row for each live session, its fields split by the unit separator. The
# loops of this script read a here-string, not a process substitution: kcov
# marks the `done < <(...)` line of a loop as missed even when the loop runs.
rows="$(printf '%s' "$live" | jq -r ' # kcov-exclude-line
  # kcov-exclude-start
  .[] | select(type == "object" and (.sessionId | type == "string") and (.cwd | type == "string"))
  | [.sessionId,
     (if (.id | type == "string") and (.id | length) >= 8 then .id[0:8] else "" end),
     (.name // "-" | tostring),
     (if (.status | type == "string") then .status else "no status" end),
     .cwd]
  | map(gsub("[\u001f\n\r]"; " ")) | join("\u001f")
  # kcov-exclude-end
  ')"
folders=()
busy_folders=()
idle_rows=()
while IFS=$'\x1f' read -r r_sid r_job r_name r_status r_cwd; do
  [ -n "$r_sid" ] || continue
  r_top="$({ cd "$r_cwd" && cd "$(git rev-parse --show-toplevel)" && pwd -P; } 2>/dev/null)" || continue
  [ "$r_top" = "$top" ] || continue
  is_self=0
  if [ -n "$self_id" ] && [ "$r_sid" = "$self_id" ]; then
    is_self=1
  elif [ -n "$self_first" ] && [ -n "$r_job" ] && [ "$r_job" = "${self_first:0:8}" ]; then
    is_self=1
  fi
  folder="$(folder_of "$r_sid" "$r_job")"
  [ -n "$folder" ] || folder="$(tree_folder)"
  if [ -z "$folder" ]; then
    notes+=("skipped: $r_name ($r_sid) has no session file, and the working tree has no folder, so the plan cannot find its messages") # kcov-exclude-line
    continue # kcov-exclude-line
  fi
  if [ "$is_self" -eq 0 ] && [ "$r_status" != "idle" ]; then
    notes+=("held: $r_status $r_name ($r_sid)")
    busy_folders+=("$folder")
    continue
  fi
  idle_rows+=("$folder"$'\x1f'"$r_name ($r_sid)")
done <<<"$rows"
# A second pass, after each busy row is known: a busy session can still
# change each message of its folder, also when an idle row shares it.
for row in ${idle_rows[@]+"${idle_rows[@]}"}; do
  folder="${row%%$'\x1f'*}"
  if has "$folder" ${busy_folders[@]+"${busy_folders[@]}"}; then
    notes+=("held: shared with a busy session ${row#*$'\x1f'}")
  elif ! has "$folder" ${folders[@]+"${folders[@]}"}; then
    folders+=("$folder")
  fi
done

# --- A temporary index from HEAD ---
tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT
head_index="$tmp_dir/head.index"
GIT_INDEX_FILE="$head_index" git read-tree HEAD

# path_changed <rel path> — 0 when the path has a change against HEAD.
path_changed() {
  local rc=0
  git diff HEAD --quiet -- "$1" 2>/dev/null || rc=$?
  [ "$rc" -eq 1 ] && return 0
  [ -n "$(git ls-files --others --exclude-standard -- "$1" 2>/dev/null)" ]
}

# --- The messages ---
# Parallel arrays, one item for each pending message: bash 3.2 has no
# associative array. m_paths and m_patches hold one entry per line.
plan=()
m_msgs=()
m_held=()
m_paths=()
m_patches=()
m_hashes=()
m_folders=()
# m_unverified: the patches of a held message whose bytes are not proven to
# be the ones that the message names, one per line.
m_unverified=()

# hold <entry>... — keep the scope of the held message $msg of $folder, so
# the newest-wins pass and U005 can see it. The message gets no line. A patch
# is unverified when it is missing, when its hash is not hex, or when its
# bytes do not have the hash of its blob entry: its file names prove nothing.
hold() {
  local e kind value hash f held_paths="" held_patches="" held_unverified=""
  for e in "$@"; do
    kind="${e%% *}"
    value="${e#* }"
    if [ "$kind" = "path" ]; then
      held_paths="$held_paths$(rel "$value")"$'\n'
    else
      hash=""
      if [ "$kind" = "blob" ]; then hash="${value%% *}"; value="${value#* }"; fi
      f="$(abs "$value")"
      held_patches="$held_patches$f"$'\n'
      if [ ! -f "$f" ] || ! hash_ok "$kind" "$hash" \
        || { [ -n "$hash" ] && [ "$(git hash-object --no-filters -- "$f")" != "$hash" ]; }; then
        held_unverified="$held_unverified$f"$'\n'
      fi
    fi
  done
  plan+=("$(date -r "$msg" +%s)"$'\t'"$msg"$'\t'"${#m_msgs[@]}")
  m_msgs+=("$msg")
  m_held+=(1)
  m_paths+=("$held_paths")
  m_patches+=("$held_patches")
  m_hashes+=("")
  m_folders+=("$folder")
  m_unverified+=("$held_unverified")
}

for folder in ${folders[@]+"${folders[@]}"}; do
  unscoped=0
  for msg in "$folder"/commit-msgs/*.txt; do
    [ -f "$msg" ] || continue
    entries=()
    while IFS= read -r line; do
      case "$line" in
        "# scope: path "* | "# scope: patch "* | "# scope: blob "*) entries+=("${line#\# scope: }") ;;
        *) break ;;
      esac
    done <<<"$(cat "$msg")"
    if [ "${#entries[@]}" -eq 0 ]; then
      unscoped=$((unscoped + 1))
      continue
    fi
    pending=()
    committed=()
    stale=()
    changed=()
    for e in "${entries[@]}"; do
      kind="${e%% *}"
      value="${e#* }"
      hash=""
      if [ "$kind" = "blob" ]; then hash="${value%% *}"; value="${value#* }"; fi
      if [ "$kind" = "path" ]; then
        if path_changed "$(rel "$value")"; then pending+=("$e"); else committed+=("$e"); fi
      else
        f="$(abs "$value")"
        if [ ! -f "$f" ] || ! hash_ok "$kind" "$hash"; then
          stale+=("$e")
        elif [ -n "$hash" ] && [ "$(git hash-object --no-filters -- "$f")" != "$hash" ]; then
          changed+=("$e")
        elif GIT_INDEX_FILE="$head_index" git apply --cached --check "$f" 2>/dev/null; then
          pending+=("$e")
        elif GIT_INDEX_FILE="$head_index" git apply --cached --check -R "$f" 2>/dev/null; then
          committed+=("$e")
        else
          stale+=("$e")
        fi
      fi
    done
    if [ "${#stale[@]}" -gt 0 ]; then
      notes+=("held: stale $msg (a patch is missing, or applies to HEAD neither way: ${stale[*]})")
      hold ${pending[@]+"${pending[@]}"} "${stale[@]}" ${changed[@]+"${changed[@]}"}
      continue
    fi
    if [ "${#changed[@]}" -gt 0 ]; then
      notes+=("held: changed $msg (a patch is not the one the message names: ${changed[*]})")
      hold ${pending[@]+"${pending[@]}"} "${changed[@]}"
      continue
    fi
    [ "${#pending[@]}" -gt 0 ] || continue
    if [ "${#committed[@]}" -gt 0 ]; then
      notes+=("held: partial $msg (no change: ${committed[*]})")
      hold "${pending[@]}"
      continue
    fi
    paths_of=""
    patches_of=""
    hashes_of=""
    drops=()
    split=()
    for e in "${pending[@]}"; do
      kind="${e%% *}"
      value="${e#* }"
      hash="-"
      if [ "$kind" = "blob" ]; then hash="${value%% *}"; value="${value#* }"; fi
      dropped=0
      for x in ${excludes[@]+"${excludes[@]}"}; do
        xr="$(rel "$x")"
        if [ "$kind" = "path" ]; then
          v="$(rel "$value")"
          if under "$v" "$xr"; then
            dropped=1
          elif under "$xr" "$v" && path_changed "$xr"; then
            split+=("$e (holds $x)")
          fi
        else
          # A name the script cannot read can be under the exclusion, so the
          # patch holds its message: no line can prove that it leaves the
          # path out.
          n_in=0
          n_out=0
          unread=0
          names="$(patch_names "$(abs "$value")")" || unread=1
          while IFS= read -r pf; do
            [ -n "$pf" ] || continue
            if under "$pf" "$xr"; then n_in=$((n_in + 1)); else n_out=$((n_out + 1)); fi
          done <<<"$names"
          if [ "$unread" -eq 1 ]; then
            split+=("$e (a file name is unreadable, so it can change $x)")
          elif [ "$n_in" -gt 0 ] && [ "$n_out" -eq 0 ]; then
            dropped=1
          elif [ "$n_in" -gt 0 ]; then
            split+=("$e (changes $x)")
          fi
        fi
      done
      if [ "$dropped" -eq 1 ]; then
        drops+=("excluded: $kind $value from $msg")
      elif [ "$kind" = "path" ]; then
        paths_of="$paths_of$(rel "$value")"$'\n'
      else
        patches_of="$patches_of$(abs "$value")"$'\n'
        hashes_of="$hashes_of$hash"$'\n'
      fi
    done
    if [ "${#split[@]}" -gt 0 ]; then
      notes+=("held: excluded $msg (no line can leave out the --exclude path: ${split[*]})")
      hold "${pending[@]}"
      continue
    fi
    notes+=(${drops[@]+"${drops[@]}"})
    if [ -z "$paths_of$patches_of" ]; then
      notes+=("excluded: $msg has no entry left")
      continue
    fi
    plan+=("$(date -r "$msg" +%s)"$'\t'"$msg"$'\t'"${#m_msgs[@]}")
    m_msgs+=("$msg")
    m_held+=(0)
    m_paths+=("$paths_of")
    m_patches+=("$patches_of")
    m_hashes+=("$hashes_of")
    m_folders+=("$folder")
    m_unverified+=("")
  done
  [ "$unscoped" -eq 0 ] || notes+=("unscoped: $unscoped message files with no scope line in $folder/commit-msgs")
done

# ordered: the indexes of the pending and the held messages, in plan order.
# The newest-wins pass removes the held ones.
# rank: the place of each message in that order, by its index.
ordered=()
rank=()
if [ "${#plan[@]}" -gt 0 ]; then
  while IFS= read -r row; do
    rank[${row##*$'\t'}]="${#ordered[@]}"
    ordered+=("${row##*$'\t'}")
  done <<<"$(printf '%s\n' "${plan[@]}" | sort -t $'\t' -k1,1n -k2,2)"
fi

# overlap <a> <b> — compare the messages with the indexes <a> and <b>.
#   0  a proven overlap: the two take the same path, or a path of one holds
#      a file of a patch of the other
#   2  an unknown overlap: a patch of one has a file name that the script
#      cannot read, or is unverified (see hold), so a file of it can be
#      under a path of the other
#   1  no overlap
# With 0 and 2, it sets overlap_why to the text for a U005 error.
overlap_why=""
overlap() {
  local a="$1" b="$2" pa pb pair x y px patch names unread pf unknown=""
  while IFS= read -r pa; do
    [ -n "$pa" ] || continue
    while IFS= read -r pb; do
      [ -n "$pb" ] || continue
      if under "$pa" "$pb" || under "$pb" "$pa"; then
        overlap_why="path '$pa' of ${m_msgs[$a]} and path '$pb' of ${m_msgs[$b]} overlap"
        return 0
      fi
    done <<<"${m_paths[$b]}"
  done <<<"${m_paths[$a]}"
  for pair in "$a $b" "$b $a"; do
    x="${pair% *}"
    y="${pair#* }"
    while IFS= read -r px; do
      [ -n "$px" ] || continue
      while IFS= read -r patch; do
        [ -n "$patch" ] || continue
        case $'\n'"${m_unverified[$y]}" in
          *$'\n'"$patch"$'\n'*)
            [ -n "$unknown" ] \
              || unknown="patch '$patch' of ${m_msgs[$y]} is not proven to be the one that the message names, so a file of it can be under path '$px' of ${m_msgs[$x]}"
            continue
            ;;
        esac
        unread=0
        names="$(patch_names "$patch")" || unread=1
        while IFS= read -r pf; do
          [ -n "$pf" ] || continue
          if under "$pf" "$px"; then
            overlap_why="path '$px' of ${m_msgs[$x]} holds file '$pf' of a patch of ${m_msgs[$y]}"
            return 0
          fi
        done <<<"$names"
        if [ "$unread" -eq 1 ] && [ -z "$unknown" ]; then
          unknown="a file name of patch '$patch' of ${m_msgs[$y]} is unreadable, so it can be under path '$px' of ${m_msgs[$x]}"
        fi
      done <<<"${m_patches[$y]}"
    done <<<"${m_paths[$x]}"
  done
  [ -n "$unknown" ] || return 1
  overlap_why="$unknown"
  return 2
}

# --- The newest message of a folder wins ---
# From the newest message to the oldest. A held message always stays as a
# blocker. A pending message stays when it has no proven overlap with a newer
# message of its folder that stays. So a message that only overlaps a
# superseded one is still in the plan.
kept=()
blockers=()
for ((i = ${#ordered[@]} - 1; i >= 0; i--)); do
  a="${ordered[$i]}"
  if [ "${m_held[$a]}" -eq 1 ]; then
    blockers+=("$a")
    continue
  fi
  by=""
  for b in ${kept[@]+"${kept[@]}"} ${blockers[@]+"${blockers[@]}"}; do
    [ "${m_folders[$a]}" = "${m_folders[$b]}" ] || continue
    rc=0
    overlap "$a" "$b" || rc=$?
    if [ "$rc" -eq 0 ]; then
      by="$b"
      break
    fi
  done
  if [ -z "$by" ]; then
    kept=("$a" ${kept[@]+"${kept[@]}"})
  elif [ "${m_held[$by]}" -eq 1 ]; then
    notes+=("held: superseded ${m_msgs[$a]} (by the newer ${m_msgs[$by]}, which takes the same path and is held)")
  else
    notes+=("held: superseded ${m_msgs[$a]} (by the newer ${m_msgs[$by]}, which takes the same path)")
  fi
done
ordered=(${kept[@]+"${kept[@]}"})

# --- U005: two messages take the same path ---
for a in ${ordered[@]+"${ordered[@]}"}; do
  for b in ${ordered[@]+"${ordered[@]}"}; do
    [ "$a" -lt "$b" ] || continue
    rc=0
    overlap "$a" "$b" || rc=$?
    [ "$rc" -eq 1 ] || die "$ERR_OVERLAP" "$overlap_why"
  done
done

# --- U005: a message with a line and a held message ---
# The line of a kept message must not stage a file that a held message
# takes. A held message of another folder counts at each age. In the same
# folder only a newer one counts, because the newest message wins; a proven
# overlap with it is gone by now, so only an unknown one is left.
for a in ${ordered[@]+"${ordered[@]}"}; do
  for b in ${blockers[@]+"${blockers[@]}"}; do
    if [ "${m_folders[$a]}" = "${m_folders[$b]}" ]; then
      [ "${rank[$b]}" -gt "${rank[$a]}" ] || continue
    fi
    rc=0
    overlap "$a" "$b" || rc=$?
    [ "$rc" -eq 1 ] \
      || die "$ERR_OVERLAP" "$overlap_why; ${m_msgs[$b]} is held, so its session must write its message again"
  done
done

# --- U007: the index must equal HEAD ---
if [ "${#ordered[@]}" -gt 0 ]; then
  git diff --cached --quiet \
    || die "$ERR_INDEX" "the index holds staged changes, so the first commit would take them too; unstage them with 'git restore --staged :/' and run the plan again"
fi

# --- U006: run the plan in a temporary index ---
sim_index="$tmp_dir/plan.index"
cp "$head_index" "$sim_index"
# touched: one "<file><TAB><message>" line for each file that a message
# before changed. The files of a message join it after its own lines, so a
# failed patch never names its own message as the earlier one.
touched=""
for k in ${ordered[@]+"${ordered[@]}"}; do
  msg="${m_msgs[$k]}"
  own=""
  paths=()
  while IFS= read -r p; do [ -z "$p" ] || paths+=("$p"); done <<<"${m_paths[$k]}"
  if [ "${#paths[@]}" -gt 0 ]; then
    GIT_INDEX_FILE="$sim_index" git add -A -- "${paths[@]}" 2>/dev/null \
      || die "$ERR_APPLY" "the paths of $msg do not stage: ${paths[*]}"
  fi
  while IFS= read -r patch; do
    [ -n "$patch" ] || continue
    if ! GIT_INDEX_FILE="$sim_index" git apply --cached "$patch" 2>/dev/null; then
      earlier=""
      while IFS= read -r pf; do
        [ -n "$pf" ] || continue
        hit="$(printf '%s' "$touched" | awk -F '\t' -v f="$pf" '$1 == f { m = $2 } END { print m }')"
        [ -z "$hit" ] || earlier="$hit"
      done <<<"$(patch_files "$patch")"
      if [ -n "$earlier" ]; then
        die "$ERR_APPLY" "patch $patch of $msg does not apply after $earlier, which changes the same file; make one of the two patches again after the other commit"
      fi
      die "$ERR_APPLY" "patch $patch of $msg does not apply after the lines before it"
    fi
    own="$own$(patch_files "$patch")"$'\n'
  done <<<"${m_patches[$k]}"
  for p in ${paths[@]+"${paths[@]}"}; do own="$own$p"$'\n'; done
  while IFS= read -r pf; do
    [ -z "$pf" ] || touched="$touched$pf"$'\t'"$msg"$'\n'
  done <<<"$own"
done

# --- Output ---
count="${#ordered[@]}"
if [ "$count" -eq 1 ]; then
  echo "Plan for $top: 1 commit"
else
  echo "Plan for $top: $count commits"
fi
for k in ${ordered[@]+"${ordered[@]}"}; do
  msg="${m_msgs[$k]}"
  line="!"
  sep=""
  # The hash test of each patch with a recorded hash comes first, before the
  # git add and each apply, so a patch that changes after the plan stops the
  # line while the index still equals HEAD.
  while IFS= read -r patch <&3 && IFS= read -r hash <&4; do
    [ -n "$patch" ] && [ "$hash" != "-" ] || continue
    line="$line$sep [ \"\$(git hash-object --no-filters -- $(quote "$patch"))\" = $(quote "$hash") ]"
    sep=" &&"
  done 3<<<"${m_patches[$k]}" 4<<<"${m_hashes[$k]}"
  add=""
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    add="$add $(quote "$(abs "$p")")"
  done <<<"${m_paths[$k]}"
  if [ -n "$add" ]; then
    line="$line$sep git add --$add"
    sep=" &&"
  fi
  while IFS= read -r patch; do
    [ -n "$patch" ] || continue
    line="$line$sep git -C $(quote "$top") apply --cached $(quote "$patch")"
    sep=" &&"
  done <<<"${m_patches[$k]}"
  echo "$line$sep git -c core.commentChar='#' commit --cleanup=strip -F $(quote "$msg")"
done
if [ "${#notes[@]}" -gt 0 ]; then
  echo "Not in the plan:"
  printf '%s\n' "${notes[@]}"
fi
