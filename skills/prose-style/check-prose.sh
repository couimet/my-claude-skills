#!/usr/bin/env bash
#
# check-prose.sh — Report the mechanical prose violations in a generated file.
#
# The prose rules in /prose-style split into two kinds. The mechanical ones are
# exactly detectable from the text, and this script owns them. The judgment
# ones (AI-writing tells, vague attributions, generic positive conclusions) are
# not, and a reader still has to make those.
#
# The point is token cost, not convenience. Re-reading a generated file to
# check it by eye pulls the whole file back into context; this prints a handful
# of line numbers instead. A script's source never enters context, only its
# stdout. That is the same trade extract-answers.sh already makes.
#
# Usage: check-prose.sh <file>
#
# Output (stdout, one finding per line):
#   <line>: <CODE> <message>
#
# Codes:
#   P001  mid-paragraph line break (hard wrap)
#   P002  backtick-wrapped code reference
#   P003  plain-text line reference ("lines 26-37", "Line 539")
#   P004  short-form GitHub reference (#NNN, PR #NNN, issue #NNN)
#   P005  relative .claude-work/ path
#   P006  filler or marketing phrase ("in order to", "seamless", "robust")
#   P007  em dash
#   P008  mid-stream self-correction phrase ("oh wait", "I now realize", "hmm")
#         A URL token is stripped before P006, P007, and P008, because a URL
#         path can hold any of the three and every URL must stay unchanged.
#         An inline code span is stripped too, because a command is not prose
#         and its text must stay as the writer typed it.
#         A bare code reference such as src/parser.ts#L42 is stripped for the
#         same reason: /prose-style Rule 2 requires the bare form, so a
#         flagged word inside its path would be a finding nobody can avoid.
#
# A front-matter line `prose-check: skip` suppresses every finding below the
# block. /draft-issue writes the field when it imports a file, because the
# importer must keep that body verbatim and the prose it reports on is the
# author's, not the writer's. A file without the field is checked as before.
#
# Exit codes:
#   0  — no findings
#   1  — findings printed to stdout
#   2  — usage or read error (stderr)

set -euo pipefail

usage() {
  cat <<'EOF'
Usage: check-prose.sh <file>

Reports mechanical prose violations by line number. Prints nothing and exits 0
when the file is clean. Exits 1 when it finds something, 2 on a usage error.

A front-matter line `prose-check: skip` suppresses every finding below the
front-matter block.

Codes:
  P001 hard wrap          P005 relative .claude-work/ path
  P002 backtick code ref  P006 filler or marketing phrase
  P003 plain-text line ref P007 em dash
  P004 short-form GitHub ref P008 self-correction phrase

  --help  Show this help message
EOF
}

if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
  usage
  exit 0
fi

if [ "$#" -ne 1 ]; then
  echo "check-prose P000 error: expected exactly one file path, got $#" >&2
  usage >&2
  exit 2
fi

FILE="$1"
if [ ! -f "$FILE" ]; then
  echo "check-prose P000 error: '$FILE' is not a readable file" >&2
  exit 2
fi

findings=0
report() {
  printf '%s: %s %s\n' "$1" "$2" "$3"
  findings=1
}

# Fenced code blocks, tables and list items are exempt from every rule here.
# A fence opens on any line whose first non-space characters are a run of
# three or more backticks or three or more tildes, so an indented fence inside
# a list still closes correctly. The fence holds that opening run, and it
# closes only on a run of the same character that is at least as long, with
# nothing after it but spaces. So a backtick line inside a tilde block, a
# shorter run, or a run with an info string such as ~~~python is fence
# content. The space class also holds the \r of a CRLF line.
# Markdown allows a fence up to three leading spaces and treats a fourth as
# indented content, so the line is trimmed of at most three before the marker
# is tested.
fence=""
fence_re='^(```+|~~~+)'
lineno=0
prev_text=""
prev_no=0
prev_label=0

# A front-matter block holds machine fields, not prose, so every rule skips
# it. The block opens only when the first non-empty line of the file is a bare
# ---, and it closes at the next line that starts with ---. A --- anywhere
# later stays a thematic break.
seen_content=0
in_front_matter=0
skip=0

# A bold label line, **Key:** value, starts a header field. Two such lines in a
# row are a header block, not a wrapped paragraph, so P001 skips that pair. A
# bold label line followed by any other prose line is still checked.
label_re='^\*\*[^*]+:\*\*'

while IFS= read -r line || [ -n "$line" ]; do
  lineno=$((lineno + 1))

  if [ "$in_front_matter" -eq 1 ]; then
    case "$line" in
      '---'*) in_front_matter=0 ;;
    esac
    if [[ "$line" =~ ^prose-check:[[:space:]]*skip[[:space:]]*$ ]]; then
      skip=1
    fi
    continue
  fi
  if [ "$skip" -eq 1 ]; then
    prev_text=""
    continue
  fi
  if [ "$seen_content" -eq 0 ] && [ -n "$line" ]; then
    seen_content=1
    if [ "$line" = "---" ]; then
      in_front_matter=1
      continue
    fi
  fi

  unindented="$line"
  for _ in 1 2 3; do unindented="${unindented# }"; done
  if [[ "$unindented" =~ $fence_re ]]; then
    run="${BASH_REMATCH[1]}"
    if [ -z "$fence" ]; then
      fence="$run"
      prev_text=""
      continue
    fi
    if [ "${run:0:1}" = "${fence:0:1}" ] && [ "${#run}" -ge "${#fence}" ] \
      && [[ "${unindented:${#run}}" =~ ^[[:space:]]*$ ]]; then
      fence=""
      continue
    fi
  fi
  [ -n "$fence" ] && continue

  # Structural lines are never prose: headings, table rows, list items,
  # blockquotes, thematic breaks, machine comment lines, and the answer-region
  # delimiters /question-format defines. A list marker carries its trailing
  # space, so a bold label such as **Related:** stays prose and is still
  # checked, which is the form P004 misses most. A bare --- stays excluded: a
  # front-matter delimiter and a thematic break end no sentence, and reading
  # either as prose reports the line below it as a wrap. A comment line is
  # machine data: /question-format puts the grill identity in one, and its text
  # is a filename the writer cannot change.
  case "$line" in
    '#'* | '|'* | '- '* | '* '* | '---'* | '>'* | '</A'* | '<!--'* | [0-9]'.'* | '    '*)
      prev_text=""
      continue
      ;;
  esac

  if [ -z "$line" ]; then
    prev_text=""
    continue
  fi

  # --- P001: mid-paragraph line break -------------------------------------
  # A paragraph is one continuous line. Two consecutive non-blank prose lines
  # therefore mean the first was wrapped. Only flag when the previous line
  # does not end a sentence, so a deliberate two-sentence block is not a
  # finding and the common failure (a wrap mid-sentence) still is.
  cur_label=0
  [[ "$line" =~ $label_re ]] && cur_label=1
  if [ -n "$prev_text" ] \
    && ! { [ "$prev_label" -eq 1 ] && [ "$cur_label" -eq 1 ]; } \
    && ! printf '%s' "$prev_text" | grep -qE '[].:;?!)"'"'"'`]$'; then
    report "$prev_no" "P001" "mid-paragraph line break (hard wrap)"
  fi

  # --- P002: backtick-wrapped code reference ------------------------------
  # Backticks become part of the parsed path and break navigation.
  # shellcheck disable=SC2016 # the backticks are the literal being matched
  if printf '%s' "$line" | grep -qE '`[A-Za-z0-9_./-]+\.[A-Za-z0-9]+#L[0-9]+[^`]*`'; then
    report "$lineno" "P002" "backtick-wrapped code reference"
  fi

  # --- P003: plain-text line reference ------------------------------------
  if printf '%s' "$line" | grep -qiE '\b(lines?[[:space:]]+[0-9]+([[:space:]]*[-to]+[[:space:]]*[0-9]+)?)\b'; then
    report "$lineno" "P003" "plain-text line reference; use path#L42 instead"
  fi

  # --- P004: short-form GitHub reference ----------------------------------
  # A bare #NNN, optionally prefixed by PR or issue. Skip a markdown heading
  # (already excluded above) and an anchor inside a URL.
  if printf '%s' "$line" | grep -qE '(^|[^A-Za-z0-9_/#])((PR|pr|issue|Issue)[[:space:]]+)?#[0-9]+\b'; then
    report "$lineno" "P004" "short-form GitHub reference; use the full URL"
  fi

  # --- P005: relative .claude-work/ path ----------------------------------
  if printf '%s' "$line" | grep -qE '(^|[^/A-Za-z0-9_.])\.claude-work/'; then
    report "$lineno" "P005" "relative .claude-work/ path; report it absolute"
  fi

  # --- P006 to P008: filler, em dash, self-correction ----------------------
  # A URL path can hold a flagged word, an em dash, or a phrase, and the
  # writer must keep every URL. Remove a complete quoted destination first, so
  # a parenthesis or an apostrophe inside it stays hidden. Then remove a bare
  # or Markdown URL, which ends at the first space or at the character that
  # closes the destination. Adjacent link text stays, so `href="…">word</a>`
  # keeps the word.
  #
  # An inline code span goes next. A command such as `git switch <branch>` is
  # text the writer must keep as it is, so a flagged word inside it is not a
  # finding. P002 still reads the whole line, because a code reference is
  # exactly what it looks for.
  # A bare code reference with a line anchor is last. It covers a single line,
  # a range such as #L42-L50, and a character-precision anchor such as #L42C10.
  # /prose-style Rule 2 requires this bare form, and a path can hold a flagged
  # word, so a finding there would be one the writer cannot remove.
  prose_text=$(printf '%s' "$line" | sed -E -e 's#"[[:space:]]*https?://[^"[:space:]]*"##g' -e "s#'[[:space:]]*https?://[^'[:space:]]*'##g")
  prose_text=$(printf '%s' "$prose_text" | sed -E 's#https?://[^[:space:]<>"'\''`)]*##g')
  # shellcheck disable=SC2016 # the backticks are the literal being matched
  prose_text=$(printf '%s' "$prose_text" | sed -E 's/`+[^`]*`+//g')
  prose_text=$(printf '%s' "$prose_text" | sed -E 's/[A-Za-z0-9_./-]+\.[A-Za-z0-9]+#L[0-9]+[A-Za-z0-9-]*//g')
  if printf '%s' "$prose_text" | grep -qiE '\b(in order to|due to the fact that|seamless|robust)\b'; then
    report "$lineno" "P006" "filler or marketing phrase; use a plain word"
  fi

  # --- P007: em dash ------------------------------------------------------
  if printf '%s' "$prose_text" | grep -q '—'; then
    report "$lineno" "P007" "em dash; use a comma, a colon, or a period"
  fi

  # --- P008: mid-stream self-correction phrase ----------------------------
  if printf '%s' "$prose_text" | grep -qiE '\b(oh wait|I now realize|hmm)\b'; then
    report "$lineno" "P008" "self-correction phrase; remove the in-progress wording"
  fi

  prev_text="$line"
  prev_no="$lineno"
  prev_label="$cur_label"
done < "$FILE"

# A trailing wrapped line has no successor to trigger the P001 check above,
# and a paragraph that ends without terminal punctuation is not a wrap.
exit "$findings"
