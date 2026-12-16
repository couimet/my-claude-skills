#!/usr/bin/env bats
#
# Tests for the /tackle-pr-comment commit-message flow. The message is created
# after implementation and the project's checks, never asked for up front.

bats_require_minimum_version 1.7.0

load test_helper

SKILL="$PROJECT_ROOT/skills/tackle-pr-comment/SKILL.md"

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
  printf '%s\n' "$STEP9_SECTION" | grep -q -- "--path"
  printf '%s\n' "$STEP9_SECTION" | grep -q -- "--patch"
  printf '%s\n' "$STEP9_SECTION" | grep -q "untracked"
}
