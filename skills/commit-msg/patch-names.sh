#!/usr/bin/env bash
#
# patch-names.sh — Sourced helper. Defines patch_names, which prints the files
# of a patch for commit-scope.sh and commit-plan.sh.
#
# patch_names <patch> — print each file that a section of <patch> changes, one
# per line, relative to the repository root, deduplicated. The names come from
# the header of each `diff --git` section, so a binary section and a section
# with only a mode change give their files too:
#   - `diff --git a/<P> b/<P>`, when both sides name the same file;
#   - `rename from`, `rename to`, `copy from`, and `copy to`;
#   - `--- a/<P>` and `+++ b/<P>`, before the first hunk of the section.
# A name that git quoted (C style, in double quotes, with backslash escapes
# and octal bytes such as \303\251) prints decoded. The decoder runs in the C
# locale so each octal escape gives one raw byte, as in the path name.
# Returns 2 when a section gives no name, for example when a quoted name does
# not close, or when a decoded name holds a newline that would split the name
# over two output lines. The names of the other sections still print.

patch_names() {
  LC_ALL=C awk '
    # kcov-exclude-start
    function close_section() { if (open && !named) bad = 1 }

    # decode <q> — print the text of a git-quoted name, without the quotes.
    function decode(q,   out, i, c, v, digits, n) {
      out = ""; i = 2; n = length(q)
      while (i < n) {
        c = substr(q, i, 1)
        if (c != "\\") { out = out c; i++; continue }
        i++; c = substr(q, i, 1)
        if (c == "a") { out = out sprintf("%c", 7); i++ }
        else if (c == "b") { out = out sprintf("%c", 8); i++ }
        else if (c == "t") { out = out "\t"; i++ }
        else if (c == "n") { out = out "\n"; i++ }
        else if (c == "v") { out = out sprintf("%c", 11); i++ }
        else if (c == "f") { out = out sprintf("%c", 12); i++ }
        else if (c == "r") { out = out sprintf("%c", 13); i++ }
        else if (c == "\\" || c == "\"") { out = out c; i++ }
        else if (c ~ /^[0-7]$/) {
          v = 0; digits = 0
          while (digits < 3 && substr(q, i, 1) ~ /^[0-7]$/) {
            v = v * 8 + substr(q, i, 1); i++; digits++
          }
          out = out sprintf("%c", v)
        }
        else { out = out c; i++ }
      }
      return out
    }

    # quoted_ok <q> — true when <q> is a git-quoted token: it starts with a
    # double quote and ends with an unescaped double quote, and no unescaped
    # double quote sits before the end.
    function quoted_ok(q,   i, n, c) {
      n = length(q)
      if (n < 2 || substr(q, 1, 1) != "\"") return 0
      i = 2
      while (i <= n) {
        c = substr(q, i, 1)
        if (c == "\\") { i += 2; continue }
        if (c == "\"") return (i == n)
        i++
      }
      return 0
    }

    # has_newline <p> — mark a decoded name that holds a newline, which
    # would print as two records, and tell the caller to print nothing.
    function has_newline(p) {
      if (index(p, "\n")) { bad = 1; return 1 }
      return 0
    }

    # try_pair <left> <right> — print the path when the two sides of a
    # `diff --git` line name the same file. A quoted side must close.
    function try_pair(l, r,   lq, rq) {
      lq = (substr(l, 1, 1) == "\"")
      rq = (substr(r, 1, 1) == "\"")
      if (lq && !quoted_ok(l)) return 0
      if (rq && !quoted_ok(r)) return 0
      if (lq) l = decode(l)
      if (rq) r = decode(r)
      if (has_newline(l) || has_newline(r)) return 1
      if (substr(l, 1, 2) == "a/" && substr(r, 1, 2) == "b/" && substr(l, 3) == substr(r, 3)) {
        print substr(l, 3); named = 1; return 1
      }
      return 0
    }

    /^diff --git / {
      close_section()
      open = 1; named = 0; header = 1
      s = substr($0, 12)
      start = 1
      while (1) {
        rel = index(substr(s, start), " ")
        if (rel == 0) break
        pos = start + rel - 1
        if (try_pair(substr(s, 1, pos - 1), substr(s, pos + 1))) break
        start = pos + 1
      }
      next
    }
    !header { next }
    /^@@/ || /^GIT binary patch/ || /^Binary files / { header = 0; next }
    /^(rename|copy) (from|to) / {
      p = $0; sub(/^(rename|copy) (from|to) /, "", p)
      if (substr(p, 1, 1) == "\"") {
        if (!quoted_ok(p)) { bad = 1; next }
        p = decode(p)
      }
      if (has_newline(p)) next
      print p; named = 1; next
    }
    /^--- / {
      p = substr($0, 5); sub(/\t$/, "", p)
      if (substr(p, 1, 1) == "\"") {
        if (!quoted_ok(p)) { bad = 1; next }
        p = decode(p)
      }
      if (has_newline(p)) next
      if (substr(p, 1, 2) == "a/") { print substr(p, 3); named = 1 }
      next
    }
    /^\+\+\+ / {
      p = substr($0, 5); sub(/\t$/, "", p)
      if (substr(p, 1, 1) == "\"") {
        if (!quoted_ok(p)) { bad = 1; next }
        p = decode(p)
      }
      if (has_newline(p)) next
      if (substr(p, 1, 2) == "b/") { print substr(p, 3); named = 1 }
      next
    }
    END { close_section(); exit(bad ? 2 : 0) }
  ' "$1" | sort -u # kcov-exclude-end
  return "${PIPESTATUS[0]}"
}
