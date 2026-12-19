#!/usr/bin/env bats
#
# Tests for skills/commit-msg/commit-scope.sh — the effective diff and the
# scope record of a /commit-msg scope. Each test builds a temporary git
# repository with one commit, then changes some of its files.

bats_require_minimum_version 1.7.0

load test_helper

SCRIPT="$PROJECT_ROOT/skills/commit-msg/commit-scope.sh"
SKILL="$PROJECT_ROOT/skills/commit-msg/SKILL.md"

setup() {
  TEST_TEMP_DIR="$(cd "$(mktemp -d)" && pwd -P)"
  REPO="$TEST_TEMP_DIR/repo"
  mkdir -p "$REPO/d"
  cd "$REPO"
  git init -q
  git config user.email test@example.com
  git config user.name test
  printf '1\n2\n3\n4\n5\n6\n7\n8\n9\n10\n11\n12\n' > shared.txt
  echo a > d/a
  echo b > b
  git add .
  git commit -qm init
}

teardown() {
  rm -rf "${TEST_TEMP_DIR:?}"
}

# patch_of <file> <out> — write the working-tree diff of <file> to <out>, with
# one comment line above it, as a caller that records its work does.
patch_of() {
  { echo "# from the work of step 2"; git diff -- "$1"; } > "$2"
}

@test "commit-scope: a path gives its staged and its unstaged changes" {
  echo staged >> d/a
  git add d/a
  echo unstaged >> d/a
  run "$SCRIPT" --path d
  [ "$status" -eq 0 ]
  [[ "$output" == *"+staged"* ]] || false
  [[ "$output" == *"+unstaged"* ]] || false
}

@test "commit-scope: a change outside the scope does not reach the diff" {
  echo a2 >> d/a
  echo b2 >> b
  run "$SCRIPT" --path d
  [ "$status" -eq 0 ]
  [[ "$output" == *"d/a"* ]] || false
  [[ "$output" != *"b2"* ]] || false
}

@test "commit-scope: an untracked file under a path is a new file" {
  echo fresh > d/new
  run "$SCRIPT" --path d
  [ "$status" -eq 0 ]
  [[ "$output" == *"new file mode"* ]] || false
  [[ "$output" == *"+++ b/d/new"* ]] || false
}

@test "commit-scope: a patch prints from its first diff --git line" {
  sed -i.bak 's/^1$/one/' shared.txt && rm shared.txt.bak
  patch_of shared.txt "$TEST_TEMP_DIR/p.patch"
  run "$SCRIPT" --patch "$TEST_TEMP_DIR/p.patch"
  [ "$status" -eq 0 ]
  [[ "${lines[0]}" == "diff --git a/shared.txt b/shared.txt" ]] || false
  [[ "$output" != *"from the work of step 2"* ]] || false
}

@test "commit-scope: --record prints one line for each flag, in flag order" {
  echo a2 >> d/a
  echo b2 >> b
  sed -i.bak 's/^1$/one/' shared.txt && rm shared.txt.bak
  patch_of shared.txt "$TEST_TEMP_DIR/p.patch"
  run "$SCRIPT" --record --path b --patch "$TEST_TEMP_DIR/p.patch" --path d
  [ "$status" -eq 0 ]
  [ "${#lines[@]}" -eq 3 ]
  [ "${lines[0]}" = "# scope: path b" ]
  [ "${lines[1]}" = "# scope: blob $(git hash-object --no-filters -- "$TEST_TEMP_DIR/p.patch") $TEST_TEMP_DIR/p.patch" ]
  [ "${lines[2]}" = "# scope: path d" ]
}

@test "commit-scope: --record keeps a patch file name with a space after the hash" {
  sed -i.bak 's/^1$/one/' shared.txt && rm shared.txt.bak
  patch_of shared.txt "$TEST_TEMP_DIR/my p.patch"
  run "$SCRIPT" --record --patch "$TEST_TEMP_DIR/my p.patch"
  [ "$status" -eq 0 ]
  [ "$output" = "# scope: blob $(git hash-object --no-filters -- "$TEST_TEMP_DIR/my p.patch") $TEST_TEMP_DIR/my p.patch" ]
}

@test "commit-scope: --record prints no record when a patch cannot be hashed" {
  echo b2 >> b
  sed -i.bak 's/^1$/one/' shared.txt && rm shared.txt.bak
  patch_of shared.txt "$TEST_TEMP_DIR/p.patch"
  mkdir -p "$TEST_TEMP_DIR/bin"
  real_git="$(command -v git)"
  cat > "$TEST_TEMP_DIR/bin/git" <<STUB
#!/usr/bin/env bash
[ "\$1" = hash-object ] && exit 128
exec "$real_git" "\$@"
STUB
  chmod +x "$TEST_TEMP_DIR/bin/git"
  PATH="$TEST_TEMP_DIR/bin:$PATH" run "$SCRIPT" --record --path b --patch "$TEST_TEMP_DIR/p.patch"
  [ "$status" -eq 1 ]
  [[ "$output" == *"J004"* ]] || false
  [[ "$output" != *"# scope:"* ]] || false
}

@test "commit-scope: a relative path means the same file from a subdirectory" {
  echo a2 >> d/a
  cd d
  run "$SCRIPT" --path d
  [ "$status" -eq 0 ]
  [[ "$output" == *"+a2"* ]] || false
}

@test "commit-scope: a path with no change stops with J003" {
  run "$SCRIPT" --path b
  [ "$status" -eq 1 ]
  [[ "$output" == *"J003"* ]] || false
  [[ "$output" == *"'b'"* ]] || false
}

@test "commit-scope: a path outside the repository stops with J003" {
  run "$SCRIPT" --path /
  [ "$status" -eq 1 ]
  [[ "$output" == *"J003"* ]] || false
  [[ "$output" == *"outside the repository"* ]] || false
}

@test "commit-scope: a missing patch file stops with J004" {
  run "$SCRIPT" --patch "$TEST_TEMP_DIR/none.patch"
  [ "$status" -eq 1 ]
  [[ "$output" == *"J004"* ]] || false
  [[ "$output" == *"does not exist"* ]] || false
}

@test "commit-scope: a patch file with no diff stops with J004" {
  echo "# only a comment" > "$TEST_TEMP_DIR/empty.patch"
  run "$SCRIPT" --patch "$TEST_TEMP_DIR/empty.patch"
  [ "$status" -eq 1 ]
  [[ "$output" == *"J004"* ]] || false
  [[ "$output" == *"no 'diff --git' section"* ]] || false
}

@test "commit-scope: a file in a path and in a patch stops with J005" {
  sed -i.bak 's/^1$/one/' shared.txt && rm shared.txt.bak
  patch_of shared.txt "$TEST_TEMP_DIR/p.patch"
  run "$SCRIPT" --path shared.txt --patch "$TEST_TEMP_DIR/p.patch"
  [ "$status" -eq 1 ]
  [[ "$output" == *"J005"* ]] || false
  [[ "$output" == *"'shared.txt'"* ]] || false
}

@test "commit-scope: a path with a glob character stops with J003" {
  echo b2 >> b
  for p in '*' 'b?' '[b]'; do
    run "$SCRIPT" --path "$p"
    [ "$status" -eq 1 ]
    [[ "$output" == *"J003"* ]] || false
    [[ "$output" == *"glob character"* ]] || false
  done
}

@test "commit-scope: a path with a leading colon stops with J003" {
  echo b2 >> b
  run "$SCRIPT" --path ':b'
  [ "$status" -eq 1 ]
  [[ "$output" == *"J003"* ]] || false
  [[ "$output" == *"pathspec magic"* ]] || false
}

@test "commit-scope: a patch with only a mode change of a path file stops with J005" {
  chmod +x b
  git diff -- b > "$TEST_TEMP_DIR/mode.patch"
  run "$SCRIPT" --path b --patch "$TEST_TEMP_DIR/mode.patch"
  [ "$status" -eq 1 ]
  [[ "$output" == *"J005"* ]] || false
  [[ "$output" == *"'b'"* ]] || false
}

@test "commit-scope: a patch that renames a path file stops with J005" {
  git mv b b2
  git diff --cached -M -- b b2 > "$TEST_TEMP_DIR/rename.patch"
  run "$SCRIPT" --path b2 --patch "$TEST_TEMP_DIR/rename.patch"
  [ "$status" -eq 1 ]
  [[ "$output" == *"J005"* ]] || false
}

@test "commit-scope: a patch section with a quoted name prints its file" {
  printf 'diff --git "a/t\\tb" "b/t\\tb"\nnew file mode 100644\n' > "$TEST_TEMP_DIR/quoted.patch"
  run "$SCRIPT" --patch "$TEST_TEMP_DIR/quoted.patch"
  [ "$status" -eq 0 ]
  [[ "$output" == *'new file mode'* ]] || false
}

@test "commit-scope: a patch that renames to and from quoted names prints its files" {
  printf 'diff --git "a/t\\ta" "b/t\\tb"\nsimilarity index 100%%\nrename from "t\\ta"\nrename to "t\\tb"\n' > "$TEST_TEMP_DIR/quoted.patch"
  run "$SCRIPT" --patch "$TEST_TEMP_DIR/quoted.patch"
  [ "$status" -eq 0 ]
}

@test "commit-scope: a readable rename name does not hide a quoted one" {
  printf 'diff --git a/b "b/t\\tb"\nsimilarity index 100%%\nrename from b\nrename to "t\\tb"\n' > "$TEST_TEMP_DIR/quoted.patch"
  run "$SCRIPT" --patch "$TEST_TEMP_DIR/quoted.patch"
  [ "$status" -eq 0 ]
}

@test "commit-scope: a quoted non-ASCII patch name and its path stop with J005" {
  printf 'héllo\n' > "café.txt"
  git add "café.txt"
  git diff --cached > "$TEST_TEMP_DIR/cafe.patch"
  run "$SCRIPT" --path "café.txt" --patch "$TEST_TEMP_DIR/cafe.patch"
  [ "$status" -eq 1 ]
  [[ "$output" == *"J005"* ]] || false
}

@test "commit-scope: an untracked file with a non-ASCII name is a new file" {
  printf 'héllo\n' > "café.txt"
  run "$SCRIPT" --path "café.txt"
  [ "$status" -eq 0 ]
  [[ "$output" == *"new file mode"* ]] || false
  [[ "$output" == *"+héllo"* ]] || false
}

@test "commit-scope: an unreadable untracked file stops with J003" {
  _require_enforced_permission_bits
  echo secret > locked
  chmod 000 locked
  run "$SCRIPT" --path locked
  chmod 644 locked
  [ "$status" -eq 1 ]
  [[ "$output" == *"J003"* ]] || false
  [[ "$output" == *"cannot be read"* ]] || false
}

@test "commit-scope: an untracked broken symlink prints its new-file diff" {
  ln -s nowhere broken-link
  run "$SCRIPT" --path broken-link
  [ "$status" -eq 0 ]
  [[ "$output" == *"new file mode 120000"* ]] || false
  [[ "$output" == *"+nowhere"* ]] || false
}

@test "commit-scope: a quoted newline name in a patch stops with J004 in each header type" {
  printf '%s\n' 'diff --git "a/a\nb" "b/a\nb"' 'new file mode 100644' > "$TEST_TEMP_DIR/nl.patch"
  run "$SCRIPT" --patch "$TEST_TEMP_DIR/nl.patch"
  [ "$status" -eq 1 ]
  [[ "$output" == *"J004"* ]] || false

  printf '%s\n' 'diff --git a/old b/new' 'similarity index 100%' 'rename from old' 'rename to "new\nname"' > "$TEST_TEMP_DIR/nl.patch"
  run "$SCRIPT" --patch "$TEST_TEMP_DIR/nl.patch"
  [ "$status" -eq 1 ]
  [[ "$output" == *"J004"* ]] || false

  printf '%s\n' 'diff --git a/old b/new' 'similarity index 100%' 'copy from "old\nname"' 'copy to new' > "$TEST_TEMP_DIR/nl.patch"
  run "$SCRIPT" --patch "$TEST_TEMP_DIR/nl.patch"
  [ "$status" -eq 1 ]
  [[ "$output" == *"J004"* ]] || false

  printf '%s\n' 'diff --git a/x b/y' '--- "a/n\nl"' '+++ b/y' > "$TEST_TEMP_DIR/nl.patch"
  run "$SCRIPT" --patch "$TEST_TEMP_DIR/nl.patch"
  [ "$status" -eq 1 ]
  [[ "$output" == *"J004"* ]] || false

  printf '%s\n' 'diff --git a/x b/y' '--- a/x' '+++ "b/n\nl"' > "$TEST_TEMP_DIR/nl.patch"
  run "$SCRIPT" --patch "$TEST_TEMP_DIR/nl.patch"
  [ "$status" -eq 1 ]
  [[ "$output" == *"J004"* ]] || false
}

@test "commit-scope: a quoted name without an unescaped closing quote stops with J004" {
  printf '%s\n' 'diff --git "a/abc\" "b/abc\"' 'new file mode 100644' > "$TEST_TEMP_DIR/bad.patch"
  run "$SCRIPT" --patch "$TEST_TEMP_DIR/bad.patch"
  [ "$status" -eq 1 ]
  [[ "$output" == *"J004"* ]] || false

  printf '%s\n' 'diff --git a/old b/new' 'similarity index 100%' 'rename from old' 'rename to "abc\"' > "$TEST_TEMP_DIR/bad.patch"
  run "$SCRIPT" --patch "$TEST_TEMP_DIR/bad.patch"
  [ "$status" -eq 1 ]
  [[ "$output" == *"J004"* ]] || false

  printf '%s\n' 'diff --git a/old b/new' 'similarity index 100%' 'copy from "abc\"' 'copy to new' > "$TEST_TEMP_DIR/bad.patch"
  run "$SCRIPT" --patch "$TEST_TEMP_DIR/bad.patch"
  [ "$status" -eq 1 ]
  [[ "$output" == *"J004"* ]] || false

  printf '%s\n' 'diff --git a/x b/y' '--- "a/abc\"' '+++ b/y' > "$TEST_TEMP_DIR/bad.patch"
  run "$SCRIPT" --patch "$TEST_TEMP_DIR/bad.patch"
  [ "$status" -eq 1 ]
  [[ "$output" == *"J004"* ]] || false

  printf '%s\n' 'diff --git a/x b/y' '--- a/x' '+++ "b/abc\"' > "$TEST_TEMP_DIR/bad.patch"
  run "$SCRIPT" --patch "$TEST_TEMP_DIR/bad.patch"
  [ "$status" -eq 1 ]
  [[ "$output" == *"J004"* ]] || false
}

@test "commit-scope: a quoted name with an escaped quote is valid" {
  printf '%s\n' 'diff --git "a/q\"x" "b/q\"x"' 'new file mode 100644' > "$TEST_TEMP_DIR/q.patch"
  run "$SCRIPT" --patch "$TEST_TEMP_DIR/q.patch"
  [ "$status" -eq 0 ]
}

@test "commit-scope: an untracked file with a newline name stops with J003" {
  printf 'x\n' > "$(printf 'd/new\nout')"
  echo outside > out
  run "$SCRIPT" --path d
  [ "$status" -eq 1 ]
  [[ "$output" == *"J003"* ]] || false
  [[ "$output" == *"newline"* ]] || false
  [[ "$output" != *"outside"* ]] || false
}

@test "commit-scope: a newline name in a path does not match a patch name" {
  nl="$(printf 'd/t\nb')"
  printf '1\n' > "$nl"
  git add -- "$nl"
  git commit -qm add-nl
  printf '2\n' > "$nl"
  echo b2 >> b
  patch_of b "$TEST_TEMP_DIR/b.patch"
  run "$SCRIPT" --path d --patch "$TEST_TEMP_DIR/b.patch"
  [ "$status" -eq 0 ]
}

@test "commit-scope: patch_names prints no split name for a quoted newline" {
  printf '%s\n' 'diff --git "a/a\nb" "b/a\nb"' 'new file mode 100644' > "$TEST_TEMP_DIR/nl.patch"
  run bash -c 'source "$1"; patch_names "$2"' _ "$PROJECT_ROOT/skills/commit-msg/patch-names.sh" "$TEST_TEMP_DIR/nl.patch"
  [ "$status" -eq 2 ]
  [ -z "$output" ]
}

@test "commit-scope: a path and a patch of other files give both diffs" {
  echo a2 >> d/a
  sed -i.bak 's/^1$/one/' shared.txt && rm shared.txt.bak
  patch_of shared.txt "$TEST_TEMP_DIR/p.patch"
  run "$SCRIPT" --path d --patch "$TEST_TEMP_DIR/p.patch"
  [ "$status" -eq 0 ]
  [[ "$output" == *"+++ b/d/a"* ]] || false
  [[ "$output" == *"+++ b/shared.txt"* ]] || false
}

@test "commit-scope: a failed check prints no record" {
  run --separate-stderr "$SCRIPT" --record --path b
  [ "$status" -eq 1 ]
  [ -z "$output" ]
}

@test "commit-scope: no flag stops with J001" {
  run "$SCRIPT"
  [ "$status" -eq 1 ]
  [[ "$output" == *"J001"* ]] || false
}

@test "commit-scope: a flag with no value stops with J001" {
  run "$SCRIPT" --path
  [ "$status" -eq 1 ]
  [[ "$output" == *"J001"* ]] || false
}

@test "commit-scope: an unknown argument stops with J001" {
  run "$SCRIPT" --bogus
  [ "$status" -eq 1 ]
  [[ "$output" == *"J001"* ]] || false
}

@test "commit-scope: --help prints the usage" {
  run "$SCRIPT" --help
  [ "$status" -eq 0 ]
  [[ "$output" == *"Usage: commit-scope.sh"* ]] || false
}

@test "commit-scope: a cwd outside git stops with J002" {
  cd "$TEST_TEMP_DIR"
  run "$SCRIPT" --path d
  [ "$status" -eq 1 ]
  [[ "$output" == *"J002"* ]] || false
}

@test "commit-scope: a repository with no commit stops with J002" {
  mkdir "$TEST_TEMP_DIR/fresh"
  cd "$TEST_TEMP_DIR/fresh"
  git init -q
  run "$SCRIPT" --path d
  [ "$status" -eq 1 ]
  [[ "$output" == *"J002"* ]] || false
}

@test "commit-scope: the message keeps its scope lines out of the commit, also with another comment character" {
  echo a2 >> d/a
  { "$SCRIPT" --record --path d; printf '[feat] Add a line\n\nGenerated by /commit-msg\n'; } > "$TEST_TEMP_DIR/msg.txt"
  git add d
  git config core.commentChar ';'
  git -c core.commentChar='#' commit -q --cleanup=strip -F "$TEST_TEMP_DIR/msg.txt"
  run git log -1 --format=%B
  [[ "$output" != *"# scope:"* ]] || false
  [[ "$output" == *"[feat] Add a line"* ]] || false
}

@test "commit-msg skill: names the scope flags and the script" {
  grep -q -- "--path <path>" "$SKILL"
  grep -q -- "--patch <file>" "$SKILL"
  grep -q "commit-scope.sh" "$SKILL"
}

@test "commit-msg skill: a scoped message goes to /commit-plan, with no plain commit command" {
  grep -q "print no commit command" "$SKILL"
  grep -qF 'run `/commit-plan`' "$SKILL"
  run grep -F -- "commit --cleanup=strip -F" "$SKILL"
  [ "$status" -eq 1 ]
}

@test "commit-msg skill: a scope asks no staged question and writes no file on an error" {
  grep -q "ask no question" "$SKILL"
  grep -q "write no file" "$SKILL"
}
