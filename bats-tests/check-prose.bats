#!/usr/bin/env bats
#
# Tests for skills/prose-style/check-prose.sh — reports the mechanical prose
# violations in a generated file by line number. The point is token cost: a
# caller that re-reads its own output pulls the whole file back into context,
# where this prints a handful of lines. A script's source never enters context,
# only its stdout, which is the trade extract-answers.sh already makes.

bats_require_minimum_version 1.7.0

load test_helper

SCRIPT="$PROJECT_ROOT/skills/prose-style/check-prose.sh"

setup() {
  TEST_TEMP_DIR="$(mktemp -d)"
  TEST_TEMP_DIR="$(cd "$TEST_TEMP_DIR" && pwd -P)"
  FILE="$TEST_TEMP_DIR/doc.txt"
}

teardown() {
  rm -rf "${TEST_TEMP_DIR:?}"
}

# =============================================================
# Usage
# =============================================================

@test "check-prose: --help exits 0 and names the usage" {
  run "$SCRIPT" --help
  [ "$status" -eq 0 ]
  [[ "$output" == *"Usage: check-prose.sh"* ]] || false
}

@test "check-prose: P000 when given no argument" {
  run "$SCRIPT"
  [ "$status" -eq 2 ]
}

@test "check-prose: P000 when the file does not exist" {
  run "$SCRIPT" "$TEST_TEMP_DIR/missing.txt"
  [ "$status" -eq 2 ]
}

# =============================================================
# A clean file costs nothing
# =============================================================

@test "check-prose: a clean file prints nothing and exits 0" {
  printf '# Title\n\nOne continuous paragraph that does not wrap at any column.\n\nA second one, naming src/parser.ts#L42 bare and https://github.com/owner/repo/issues/12 in full.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

# =============================================================
# Each mechanical rule
# =============================================================

@test "check-prose: P001 flags a mid-paragraph line break" {
  printf '# Title\n\nThis paragraph was wrapped by an editor\nand continues on a second line.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 1 ]
  [[ "$output" == *"P001"* ]] || false
}

@test "check-prose: P002 flags a backtick-wrapped code reference" {
  printf '# Title\n\nSee `src/parser.ts#L42` for the detail.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 1 ]
  [[ "$output" == *"P002"* ]] || false
}

@test "check-prose: P003 flags a plain-text line reference" {
  printf '# Title\n\nThat regressed in lines 26-37 of the parser.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 1 ]
  [[ "$output" == *"P003"* ]] || false
}

@test "check-prose: P004 flags a short-form GitHub reference" {
  printf '# Title\n\nFixed by PR #42 last week.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 1 ]
  [[ "$output" == *"P004"* ]] || false
}

@test "check-prose: P005 flags a relative .claude-work path" {
  printf '# Title\n\nThe file landed in .claude-work/notes/thing.txt for review.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 1 ]
  [[ "$output" == *"P005"* ]] || false
}

@test "check-prose: P006 flags a filler or marketing phrase" {
  printf '# Title\n\nWe did it in order to make the output seamless.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 1 ]
  [[ "$output" == *"P006"* ]] || false
}

@test "check-prose: P006 ignores a flagged word inside a URL" {
  printf '# Title\n\nSee https://example.com/robust for the details.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "check-prose: P006 flags a flagged word in link text beside a URL" {
  printf '# Title\n\nSee <a href="https://example.com/docs">robust</a>.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 1 ]
  [[ "$output" == *"P006"* ]] || false
}

@test "check-prose: P006 ignores a flagged word in a quoted URL with parentheses" {
  printf '# Title\n\nSee <a href="https://example.com/a(b)/robust">docs</a>.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "check-prose: P006 ignores a flagged word in a quoted URL with an apostrophe" {
  printf '# Title\n\nSee <a href="https://example.com/it'\''s-robust">docs</a>.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "check-prose: P006 flags a phrase after a quoted URL" {
  printf '# Title\n\nThe note says "https://example.com/docs is robust".\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 1 ]
  [[ "$output" == *"P006"* ]] || false
}

@test "check-prose: P006 still flags a phrase outside a URL on the same line" {
  printf '# Title\n\nSee https://example.com/docs for a robust fix.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 1 ]
  [[ "$output" == *"P006"* ]] || false
}

@test "check-prose: P007 flags an em dash" {
  printf '# Title\n\nThe fix works — and it is small.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 1 ]
  [[ "$output" == *"P007"* ]] || false
}

@test "check-prose: P008 flags a mid-stream self-correction phrase" {
  printf '# Title\n\nOh wait, the second path is better.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 1 ]
  [[ "$output" == *"P008"* ]] || false
}

# The writer must keep every URL unchanged, so a URL that holds a flagged
# character is not a finding: the fix would break the URL.
@test "check-prose: P007 ignores an em dash inside a URL" {
  printf '# Title\n\nSee https://example.com/a—b for details.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "check-prose: P008 ignores a self-correction phrase inside a URL" {
  printf '# Title\n\nSee https://example.com/hmm for details.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "check-prose: P007 still flags an em dash outside a URL on the same line" {
  printf '# Title\n\nSee https://example.com/x for details. The fix works — and is small.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 1 ]
  [[ "$output" == *"P007"* ]] || false
}

# A command inside an inline code span is text the writer must keep as it is, so
# a flagged word there is not a finding. The prose beside the span still is.
@test "check-prose: P006 ignores a flagged word inside an inline code span" {
  printf '# Title\n\nRun `git switch robust` to return to the branch.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "check-prose: P006 still flags a flagged word outside a span on the same line" {
  printf '# Title\n\nRun `git switch main` for a robust fix.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 1 ]
  [[ "$output" == *"P006"* ]] || false
}

@test "check-prose: P007 ignores an em dash inside an inline code span" {
  printf '# Title\n\nKeep `a — b` as one name.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "check-prose: P007 still flags an em dash outside a span on the same line" {
  printf '# Title\n\nKeep `a b` as one name — it is the file.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 1 ]
  [[ "$output" == *"P007"* ]] || false
}

@test "check-prose: P008 ignores a self-correction phrase inside an inline code span" {
  printf '# Title\n\nSay `oh wait` once, and then stop.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

# A bare code reference is the form /prose-style Rule 2 requires, so a flagged
# word inside its path is not a finding. The prose beside it still is. The token
# covers a single line, a range, and a character-precision anchor.
@test "check-prose: P006 ignores a flagged word inside a bare code reference" {
  printf '# Title\n\nSee src/robust-parser.ts#L42-L50 for the change.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "check-prose: P006 still flags a flagged word beside a bare code reference" {
  printf '# Title\n\nSee src/a.ts#L42 for the robust fix.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 1 ]
  [[ "$output" == *"P006"* ]] || false
}

@test "check-prose: P008 ignores a self-correction phrase inside a bare code reference" {
  printf '# Title\n\nSee src/hmm.ts#L8C12 for the change.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

# The identity line /question-format defines is machine data, so no rule reads
# it. Its value is a filename, which can hold a flagged word and characters the
# writer cannot change. Without the exemption this file reports lines 1 and 2.
@test "check-prose: a machine comment line is not prose" {
  printf '<!-- grill: 20261209-070929-001-robust-caching-wave-1 -->\nProse that follows the identity line.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

# =============================================================
# Exemptions. A checker that cried wolf on its own documentation would be
# turned off, and these skills document the very forms it flags.
# =============================================================

@test "check-prose: a fenced block is exempt from every rule" {
  printf '# Title\n\n```text\nlines 26-37 and PR #42 and .claude-work/x.txt\nand a wrapped\nline too\n```\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "check-prose: a table row is exempt" {
  printf '# Title\n\n| Ref | Bad form |\n| --- | -------- |\n| a   | lines 26-37 |\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 0 ]
}

@test "check-prose: a list item is exempt from the wrap rule" {
  printf '# Title\n\n- one item\n- another item\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 0 ]
}

@test "check-prose: an absolute .claude-work path is not a finding" {
  printf '# Title\n\nCreated: /Users/x/project/.claude-work/notes/thing.txt\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 0 ]
}

@test "check-prose: two sentences on separate lines are not a wrap" {
  printf '# Title\n\nThe first sentence ends here.\nThe second starts here.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 0 ]
}

@test "check-prose: reports every finding, not just the first" {
  printf '# Title\n\nSee `src/parser.ts#L42` here.\n\nFixed by PR #42 last week.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 1 ]
  [ "$(printf '%s\n' "$output" | wc -l | tr -d ' ')" -eq 2 ]
}

@test "check-prose: a fence toggles at every valid indentation" {
  for indent in "" " " "  " "   "; do
    printf '# Title\n\n%s```\n%slines 26-37 inside a fence\n%s```\n' \
      "$indent" "$indent" "$indent" > "$FILE"
    run "$SCRIPT" "$FILE"
    [ "$status" -eq 0 ]
  done
}

@test "check-prose: a four-space fence stays indented content" {
  printf '# Title\n\n    ```\n    lines 26-37 indented four spaces\n    ```\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 0 ]
}

@test "check-prose: a tilde fenced block is exempt from every rule" {
  printf '# Title\n\n~~~text\nlines 26-37 and PR #42 and .claude-work/x.txt\nand a wrapped\nline too\n~~~\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

# The probe after the outer close shows that the outer fence still closes, and
# that it is the only line checked.
@test "check-prose: a backtick line inside a tilde block does not close it" {
  printf '# Title\n\n~~~markdown\nSee lines 3-4 first.\n```bash\nlines 26-37 inside\n```\n~~~\n\nSee lines 1-2 here.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 1 ]
  [ "$output" = "10: P003 plain-text line reference; use path#L42 instead" ]
}

@test "check-prose: a tilde line inside a backtick block does not close it" {
  printf '# Title\n\n```markdown\nSee lines 3-4 first.\n~~~bash\nlines 26-37 inside\n~~~\n```\n\nSee lines 1-2 here.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 1 ]
  [ "$output" = "10: P003 plain-text line reference; use path#L42 instead" ]
}

@test "check-prose: a closing run shorter than the opening run does not close the fence" {
  for c in '`' '~'; do
    printf '# Title\n\n%s\n%s\nlines 26-37 inside\n%s\n\nSee lines 1-2 here.\n' \
      "$c$c$c$c" "$c$c$c" "$c$c$c$c" > "$FILE"
    run "$SCRIPT" "$FILE"
    [ "$status" -eq 1 ]
    [ "$output" = "8: P003 plain-text line reference; use path#L42 instead" ]
  done
}

@test "check-prose: a closing run with an info string does not close the fence" {
  for c in '`' '~'; do
    printf '# Title\n\n%stext\n%spython\nlines 26-37 inside\n%s\n\nSee lines 1-2 here.\n' \
      "$c$c$c" "$c$c$c" "$c$c$c" > "$FILE"
    run "$SCRIPT" "$FILE"
    [ "$status" -eq 1 ]
    [ "$output" = "8: P003 plain-text line reference; use path#L42 instead" ]
  done
}

@test "check-prose: a closing run with trailing spaces closes the fence" {
  for c in '`' '~'; do
    printf '# Title\n\n%s\nlines 26-37 inside\n%s  \n\nSee lines 1-2 here.\n' \
      "$c$c$c" "$c$c$c" > "$FILE"
    run "$SCRIPT" "$FILE"
    [ "$status" -eq 1 ]
    [ "$output" = "7: P003 plain-text line reference; use path#L42 instead" ]
  done
}

@test "check-prose: a tilde fence toggles at every valid indentation" {
  for indent in "" " " "  " "   "; do
    printf '# Title\n\n%s~~~\n%slines 26-37 inside a fence\n%s~~~\n' \
      "$indent" "$indent" "$indent" > "$FILE"
    run "$SCRIPT" "$FILE"
    [ "$status" -eq 0 ]
  done
}

@test "check-prose: a four-space tilde line opens no fence" {
  printf '# Title\n\n    ~~~\nlines 26-37 after a four-space tilde line\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 1 ]
  [ "$output" = "4: P003 plain-text line reference; use path#L42 instead" ]
}

@test "check-prose: a bold label is prose and is checked for P004" {
  printf '# Title\n\n**Related:** PR #42 carries the change.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 1 ]
  [[ "$output" == *"P004"* ]] || false
}

@test "check-prose: a bare thematic break is exempt from the wrap rule" {
  printf '# Title\n\n---\n\nA sentence that follows the break.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 0 ]
}

@test "check-prose: an emphasis-led list item is still exempt" {
  printf '# Title\n\n- **one** item\n- **another** item\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 0 ]
}

# =============================================================
# Front matter and bold-label header blocks
# =============================================================

@test "check-prose: a front-matter block with active fields is exempt" {
  printf -- '---\ntarget-repo: owner/repo\nissue-type: Task\nparent: https://github.com/owner/repo/issues/12\n---\n\n# Title\n\nA body sentence.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "check-prose: a wrapped paragraph after the front matter still reports P001" {
  printf -- '---\ntarget-repo: owner/repo\nissue-type: Task\n---\n\n# Title\n\nThis sentence wraps\nonto a second line.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 1 ]
  [ "$output" = "8: P001 mid-paragraph line break (hard wrap)" ]
}

# /draft-issue imports a body verbatim, so the imported prose belongs to the
# author and the checker must not report it. The field is machine data, and
# filing strips it with the rest of the front matter.
@test "check-prose: prose-check: skip suppresses every finding below the front matter" {
  printf -- '---\nprose-check: skip\n---\n\n# Title\n\nThis sentence wraps\nonto a line in order to finish.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 0 ]
  [ -z "$output" ]
}

@test "check-prose: the same body without prose-check: skip still reports" {
  printf -- '---\ntarget-repo: owner/repo\n---\n\n# Title\n\nThis sentence wraps\nonto a line in order to finish.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 1 ]
  [[ "$output" == *"P001"* ]] || false
  [[ "$output" == *"P006"* ]] || false
}

@test "check-prose: prose-check: skip outside the front matter changes nothing" {
  printf -- '# Title\n\nUse in order to finish.\n\nprose-check: skip\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 1 ]
  [[ "$output" == *"P006"* ]] || false
}

@test "check-prose: a --- after prose does not open a front-matter block" {
  printf -- 'Intro sentence.\n\n---\nfirst field line\nsecond field line\n---\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 1 ]
  [[ "$output" == *"4: P001"* ]] || false
}

@test "check-prose: consecutive bold-label lines are a header block, not a wrap" {
  printf '# Title\n\n**Base branch:** origin/main\n**Parent:** none\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 0 ]
}

@test "check-prose: a bold-label line followed by a wrapped line still reports P001" {
  printf '# Title\n\n**Note:** this sentence wraps\nonto a second line.\n' > "$FILE"
  run "$SCRIPT" "$FILE"
  [ "$status" -eq 1 ]
  [ "$output" = "3: P001 mid-paragraph line break (hard wrap)" ]
}
