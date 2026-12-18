#!/usr/bin/env bats
#
# Tests for the /tackle-pr-comment commit-message flow. The message is created
# after implementation and the project's checks, never asked for up front.

bats_require_minimum_version 1.7.0

load test_helper

SKILL="$PROJECT_ROOT/skills/tackle-pr-comment/SKILL.md"
SCRIPT="$PROJECT_ROOT/skills/tackle-pr-comment/issue-comments.sh"

setup() {
  TEST_TEMP_DIR="$(mktemp -d)"
  BIN="$TEST_TEMP_DIR/bin"
  mkdir -p "$BIN"
  RECORD="$TEST_TEMP_DIR/gh-args"
  cat > "$BIN/gh" <<'STUB'
#!/usr/bin/env bash
printf '%s\n' "$*" > "$GH_ARGS_FILE"
printf '3\n'
STUB
  chmod +x "$BIN/gh"
  export GH_ARGS_FILE="$RECORD"
  export PATH="$BIN:$PATH"
}

teardown() {
  rm -rf "${TEST_TEMP_DIR:?}"
}

@test "tackle-pr-comment: never asks about a commit message before implementing" {
  ! grep -q "Would you like me to create a commit message file now?" "$SKILL"
}

@test "tackle-pr-comment: the commit-message step is the final step, after implementation" {
  STEP8_LINE=$(grep -n "^## Step 8: Implement the Accepted Feedback" "$SKILL" | cut -d: -f1)
  STEP9_LINE=$(grep -n "^## Step 9: Create the Commit Message" "$SKILL" | cut -d: -f1)

  [ -n "$STEP8_LINE" ]
  [ -n "$STEP9_LINE" ]
  [ "$STEP9_LINE" -gt "$STEP8_LINE" ]
  ! grep -q "^## Step 10" "$SKILL"
}

@test "tackle-pr-comment: the commit-message step scopes the call to the accepted feedback" {
  STEP9_SECTION=$(sed -n '/^## Step 9: Create the Commit Message/,/^### Commit Message Format/p' "$SKILL")
  printf '%s\n' "$STEP9_SECTION" | grep -q -- "--patch"
  printf '%s\n' "$STEP9_SECTION" | grep -qF -- 'make-patch.sh "<file>" "<patch-file>"'
  [[ "$STEP9_SECTION" != *"git diff"* ]] || false
  printf '%s\n' "$STEP9_SECTION" | grep -q -- "--ext patch"
  ! printf '%s\n' "$STEP9_SECTION" | grep -q -- "--path"
}

@test "tackle-pr-comment: allowed-tools has no wildcard issue route and names the wrapper" {
  TOOLS=$(grep "^allowed-tools:" "$SKILL")
  [[ "$TOOLS" == *"Bash(*/skills/commit-msg/make-patch.sh *)"* ]] || false
  [[ "$TOOLS" != *"Bash(gh api repos/*/*/issues/*)"* ]] || false
  [[ "$TOOLS" == *"Bash(*/skills/tackle-pr-comment/issue-comments.sh *)"* ]] || false
}

@test "issue-comments: --count reads the issue comment count" {
  run "$SCRIPT" owner repo 329 --count
  [ "$status" -eq 0 ]
  [ "$output" = "3" ]
  [ "$(cat "$RECORD")" = "api repos/owner/repo/issues/329 --jq .comments" ]
}

@test "issue-comments: the default lists one page of comments" {
  run "$SCRIPT" owner repo 329
  [ "$status" -eq 0 ]
  [ "$(cat "$RECORD")" = "api repos/owner/repo/issues/329/comments" ]
}

@test "issue-comments: --paginate reads every page of comments" {
  run "$SCRIPT" owner repo 329 --paginate
  [ "$status" -eq 0 ]
  [ "$(cat "$RECORD")" = "api --paginate --slurp repos/owner/repo/issues/329/comments" ]
}

@test "issue-comments: rejects an unknown flag before any call" {
  run "$SCRIPT" owner repo 329 -X PATCH
  [ "$status" -eq 1 ]
  [[ "$output" == *"I001"* ]] || false
  [ ! -e "$RECORD" ]
}

@test "issue-comments: rejects --count with --paginate" {
  run "$SCRIPT" owner repo 329 --count --paginate
  [ "$status" -eq 1 ]
  [[ "$output" == *"I001"* ]] || false
  [ ! -e "$RECORD" ]
}

@test "issue-comments: rejects a non-numeric number" {
  run "$SCRIPT" owner repo 329abc
  [ "$status" -eq 1 ]
  [[ "$output" == *"I001"* ]] || false
  [ ! -e "$RECORD" ]
}

@test "issue-comments: rejects an owner with a slash" {
  run "$SCRIPT" "own/er" repo 329
  [ "$status" -eq 1 ]
  [[ "$output" == *"I001"* ]] || false
  [ ! -e "$RECORD" ]
}

@test "issue-comments: rejects a repository with a slash" {
  run "$SCRIPT" owner "re/po" 329
  [ "$status" -eq 1 ]
  [[ "$output" == *"I001"* ]] || false
  [[ "$output" == *"invalid repository 're/po'"* ]] || false
  [ ! -e "$RECORD" ]
}

@test "issue-comments: --help prints the usage and calls nothing" {
  run "$SCRIPT" --help
  [ "$status" -eq 0 ]
  [[ "$output" == "Usage: issue-comments.sh <owner> <repo> <number> [--count | --paginate]"* ]] || false
  [[ "$output" == *"--paginate  Print every page of comments as a JSON array of pages"* ]] || false
  [ ! -e "$RECORD" ]
}
