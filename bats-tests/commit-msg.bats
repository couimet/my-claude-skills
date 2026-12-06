#!/usr/bin/env bats
#
# Tests for the stat-first diff capture that /commit-msg and /finish-issue use.
# A full diff costs many tokens, so both skills read the small --stat output
# first and read a full diff only when it is needed.

load test_helper

SKILL="$PROJECT_ROOT/skills/commit-msg/SKILL.md"
FINISH="$PROJECT_ROOT/skills/finish-issue/SKILL.md"

# =============================================================
# /commit-msg: two stats, one full diff at most
# =============================================================

@test "commit-msg: reads both --stat outputs before any full diff" {
  grep -q "^git diff --stat$" "$SKILL"
  grep -q "^git diff --cached --stat$" "$SKILL"
}

@test "commit-msg: asks the scope question only when both stats have output" {
  grep -q "Both printed output" "$SKILL"
  grep -q "Diff scope" "$SKILL"
}

@test "commit-msg: writes no file when the tree has no changes" {
  grep -q "The tree has no changes. Say so and write no file" "$SKILL"
}

@test "commit-msg: carries neither the resolved-diff block nor Output Anchors" {
  ! grep -q "Resolve the Effective Diff" "$SKILL"
  ! grep -q "Output Anchors" "$SKILL"
}

# =============================================================
# /finish-issue: stat first, targeted diff only
# =============================================================

@test "finish-issue: reads the stat before any full diff" {
  grep -q 'git diff --stat "<base-branch>\.\.HEAD"' "$FINISH"
  grep -q 'git diff "<base-branch>\.\.HEAD" -- "<path>"' "$FINISH"
}

@test "finish-issue: one report template covers both modes" {
  grep -q "=== <Issue #NUMBER | Side-Quest '<slug>'> Ready for PR ===" "$FINISH"
  ! grep -q "=== Side-Quest '<slug>' Ready for PR ===" "$FINISH"
}
