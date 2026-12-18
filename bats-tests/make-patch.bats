#!/usr/bin/env bats
#
# Tests for skills/commit-msg/make-patch.sh — the patch of one changed file,
# for a /commit-msg --patch scope. Each test builds a temporary git
# repository with one commit, then changes some of its files.

bats_require_minimum_version 1.7.0

load test_helper

SCRIPT="$PROJECT_ROOT/skills/commit-msg/make-patch.sh"
SCOPE="$PROJECT_ROOT/skills/commit-msg/commit-scope.sh"

setup() {
  TEST_TEMP_DIR="$(cd "$(mktemp -d)" && pwd -P)"
  REPO="$TEST_TEMP_DIR/repo"
  mkdir -p "$REPO/d"
  cd "$REPO"
  git init -q
  git config user.email test@example.com
  git config user.name test
  printf '1\n2\n3\n' > shared.txt
  echo a > d/a
  git add .
  git commit -qm init
  OUT="$TEST_TEMP_DIR/out.patch"
}

teardown() {
  rm -rf "${TEST_TEMP_DIR:?}"
}

# applies_to_index <patch> — the patch applies to the index, and the scope
# script accepts it.
applies_to_index() {
  git apply --cached --check "$1"
  "$SCOPE" --record --patch "$1" >/dev/null
}

@test "make-patch: a tracked file gives a patch that applies to the index" {
  echo 4 >> shared.txt
  run "$SCRIPT" shared.txt "$OUT"
  [ "$status" -eq 0 ]
  grep -q '^diff --git a/shared.txt b/shared.txt$' "$OUT"
  applies_to_index "$OUT"
}

@test "make-patch: an untracked file gives a new-file patch" {
  echo fresh > d/new
  run "$SCRIPT" d/new "$OUT"
  [ "$status" -eq 0 ]
  grep -q '^new file mode' "$OUT"
  applies_to_index "$OUT"
}

@test "make-patch: a relative path from a subdirectory names the file from the root" {
  echo fresh > d/new
  cd d
  run "$SCRIPT" new "$OUT"
  [ "$status" -eq 0 ]
  cd ..
  grep -q '^diff --git a/d/new b/d/new$' "$OUT"
  applies_to_index "$OUT"
}

@test "make-patch: an absolute path under the root names the file from the root" {
  echo fresh > d/new
  run "$SCRIPT" "$REPO/d/new" "$OUT"
  [ "$status" -eq 0 ]
  grep -q '^diff --git a/d/new b/d/new$' "$OUT"
}

@test "make-patch: the user's diff config does not reach the patch" {
  echo '*.txt diff=upper' > .git/info/attributes
  git config diff.upper.textconv 'tr a-z A-Z <'
  git config diff.external false
  git config diff.noprefix true
  git config color.ui always
  echo four >> shared.txt
  run "$SCRIPT" shared.txt "$OUT"
  [ "$status" -eq 0 ]
  grep -q '^+four$' "$OUT"
  run ! grep -q $'\033' "$OUT"
  applies_to_index "$OUT"
}

@test "make-patch: a non-empty out file is refused, and an empty one is used" {
  echo 4 >> shared.txt
  echo keep > "$OUT"
  run "$SCRIPT" shared.txt "$OUT"
  [ "$status" -eq 1 ]
  [[ "$output" == *"Y003"* ]] || false
  [ "$(cat "$OUT")" = keep ]
  : > "$OUT"
  run "$SCRIPT" shared.txt "$OUT"
  [ "$status" -eq 0 ]
  [ -s "$OUT" ]
}

@test "make-patch: a file with no change writes no patch" {
  run "$SCRIPT" shared.txt "$OUT"
  [ "$status" -eq 1 ]
  [[ "$output" == *"Y004"* ]] || false
  [ ! -e "$OUT" ]
}

@test "make-patch: a missing untracked file writes no patch" {
  run "$SCRIPT" d/none "$OUT"
  [ "$status" -eq 1 ]
  [[ "$output" == *"Y004"* ]] || false
}

@test "make-patch: an absolute path outside the repository is refused" {
  echo x > "$TEST_TEMP_DIR/outside"
  run "$SCRIPT" "$TEST_TEMP_DIR/outside" "$OUT"
  [ "$status" -eq 1 ]
  [[ "$output" == *"Y001"* ]] || false
}

@test "make-patch: a wrong argument count is a usage error" {
  run "$SCRIPT" shared.txt
  [ "$status" -eq 1 ]
  [[ "$output" == *"Y001"* ]] || false
}

@test "make-patch: --help prints the usage" {
  run "$SCRIPT" --help
  [ "$status" -eq 0 ]
  [[ "$output" == *"Usage: make-patch.sh"* ]] || false
}

@test "make-patch: a cwd outside a repository is refused" {
  cd "$TEST_TEMP_DIR"
  run "$SCRIPT" x "$OUT"
  [ "$status" -eq 1 ]
  [[ "$output" == *"Y002"* ]] || false
}
