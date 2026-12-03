#!/usr/bin/env bats

load test_helper

SKILL="$PROJECT_ROOT/skills/pre-write/SKILL.md"

# =============================================================
# Front matter
# =============================================================

@test "pre-write skill: file exists" {
  [ -f "$SKILL" ]
}

@test "pre-write skill: has name field" {
  grep -q "^name: pre-write$" "$SKILL"
}

@test "pre-write skill: is a foundation skill (user-invocable: false)" {
  grep -q "user-invocable: false" "$SKILL"
}

@test "pre-write skill: has description field" {
  grep -q "^description:" "$SKILL"
}

# =============================================================
# Content: rule correctness
# =============================================================

@test "pre-write skill: mentions /question as escape hatch" {
  grep -q "/question" "$SKILL"
}

@test "pre-write skill: names at least one forbidden phrase" {
  grep -qE '"oh wait"|"I now realize"|self-correction' "$SKILL"
}
