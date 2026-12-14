#!/usr/bin/env bats
#
# Tests for scripts/coverage-docker.sh. The wrapper runs the real coverage step
# in Docker, so these tests stub `docker` and check the errors and the commands
# it composes, not the instrumented run itself. The run is the CI job's job.

bats_require_minimum_version 1.7.0

load test_helper

SCRIPT="$PROJECT_ROOT/scripts/coverage-docker.sh"

setup() {
  TEST_TEMP_DIR="$(mktemp -d)"
  TEST_TEMP_DIR="$(cd "$TEST_TEMP_DIR" && pwd -P)"
  STUB_BIN="$TEST_TEMP_DIR/bin"
  mkdir -p "$STUB_BIN"
}

teardown() {
  rm -rf "${TEST_TEMP_DIR:?}"
}

# _stub_docker <info exit code> — a docker that records each call and answers
# `info` with the given exit code.
_stub_docker() {
  {
    printf '#!/usr/bin/env bash\n'
    printf 'printf "%%s\\n" "$*" >> %s/docker.log\n' "$TEST_TEMP_DIR"
    printf 'case "$1" in info) exit %s ;; esac\n' "$1"
    printf 'exit 0\n'
  } > "$STUB_BIN/docker"
  chmod +x "$STUB_BIN/docker"
}

@test "coverage-docker: D001 when docker is not on PATH" {
  local bare
  bare="$(_stub_path_without "$TEST_TEMP_DIR/nodocker" docker)"
  run env PATH="$bare" "$SCRIPT" "$TEST_TEMP_DIR/out"
  [ "$status" -eq 1 ]
  [[ "$output" == *"D001"* ]] || false
}

@test "coverage-docker: D002 when the daemon does not answer" {
  _stub_docker 1
  run env PATH="$STUB_BIN:$PATH" "$SCRIPT" "$TEST_TEMP_DIR/out"
  [ "$status" -eq 1 ]
  [[ "$output" == *"D002"* ]] || false
}

@test "coverage-docker: builds the image and mounts the repository and the report folder" {
  _stub_docker 0
  run env PATH="$STUB_BIN:$PATH" "$SCRIPT" "$TEST_TEMP_DIR/out"
  [ "$status" -eq 0 ]
  [ -d "$TEST_TEMP_DIR/out" ]
  grep -q '^build ' "$TEST_TEMP_DIR/docker.log"
  local runline
  runline="$(grep '^run ' "$TEST_TEMP_DIR/docker.log")"
  [[ "$runline" == *"--volume $PROJECT_ROOT:/work"* ]] || false
  [[ "$runline" == *"--volume $TEST_TEMP_DIR/out:/out"* ]] || false
  [[ "$runline" == *"my-claude-skills-coverage:local"* ]] || false
  [[ "$runline" == *"bash scripts/shell-coverage.sh /out"* ]] || false
}
