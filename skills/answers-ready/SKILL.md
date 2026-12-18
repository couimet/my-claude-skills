---
name: answers-ready
version: 2026.12.02@ee48e91
description: Collect a user's acknowledgment from a questions wave file or a working document, without reading either into context. Resolves the wave when no path is given, and owns the procedure for finalizing a pending stub.
argument-hint: '[path-to-wave-file]'
user-invocable: true
allowed-tools: Read, Bash(*/skills/question/extract-answers.sh *), Bash(*/skills/answers-ready/find-waves.sh *), Bash(*/skills/answers-ready/classify-ack.sh *), Bash(*/skills/answers-ready/find-pending-stub.sh *), AskUserQuestion
---

# Answers Ready

The user has finished an acknowledgment file. Collect it and continue the work that was waiting on it.

Two kinds of file carry one. A questions wave file holds `ANNN:` answers, in the `/question-format` shape. A `/tackle-pr-comment` working document holds `Decision:` lines instead. Both name this skill in their paste-back block.

**Input:** $ARGUMENTS (optional absolute path to the file)

**Two signals mean the answers are ready, and no others:** the exact `/answers-ready <path>` invocation, and a wave-file path followed by `ready`. The second is what a user types unprompted, and recognising only the first fails it silently.

## Step 1: Resolve the file

Remove an exact standalone trailing `ready` token from `$ARGUMENTS` first: it is the second signal above, not part of the path. With a path in what remains, use it. With nothing left, run:

```bash
~/.claude/skills/answers-ready/find-waves.sh
```

It prints one `<sequence><TAB><path><TAB><marked count>` line per grill sequence whose newest wave still carries an unanswered question.

- **One line:** use that path.
- **Several lines:** two grills are open. Ask which one with `AskUserQuestion`, listing each sequence name. Never guess.
- **No lines:** every open wave is fully answered. Say so and stop.
- **Error `W002`:** there is no questions directory. Relay any stderr line naming a hidden questions folder, then stop.

## Step 2: Classify, then read the right way

A wave file and a working document need different readers, and passing one to the other's reader fails. Classify first:

```bash
~/.claude/skills/answers-ready/classify-ack.sh "<path>"
```

- **`KIND: wave`** — continue with Step 3.
- **`KIND: document`** — the same call already printed `DECISIONS:`, `UNACKNOWLEDGED:`, and one line per decision still carrying `[RECOMMENDED]`. Go to Step 3b.
- **Exit 1 (`C003`)** — the path is neither shape. Name both shapes, and stop. Do not guess.

For a wave file, extract the answers:

```bash
~/.claude/skills/question/extract-answers.sh "<path>"
```

Run it once per wave file of the sequence, because a resume needs every wave's answers, not just the newest.

**Never read the wave file.** It runs to thousands of tokens; its answers run to dozens. A script's source never enters context, only its stdout, which is why this filtering is free. The extractor prints each answer beside the option it names, so the answers are actionable without the questions in view, and it prints `Held:` and `Retired:` in full.

## Step 3: Act on a wave file's answers

Find the pending stub of this grill first:

```bash
~/.claude/skills/answers-ready/find-pending-stub.sh "<path>"
```

It prints the pending stub of this grill, or nothing. The wave's identity line names the grill's first wave, so a stub whose banner names that wave matches even when the wave carries no identity. Two files with no identity match by sequence. A printed path goes to Step 4. Ask which one with `AskUserQuestion` when it prints several. With none, act on the extractor's output:

- `UNANSWERED:` lists answers still carrying `[RECOMMENDED]`. **Stop.** Name those questions and wait. A standing marker never means acceptance.
- `HELD:` above zero means the grill is paused. Resume it with `/g2q` rather than finalizing.
- `ACKNOWLEDGED: 0 of 0` with `RETIRED:` above zero is a terminal wave: the grill is complete.
- Otherwise fold the answers into the work that was waiting, using the option text the extractor printed beside each letter.

## Step 3b: Act on a working document's decisions

- **`UNACKNOWLEDGED:` above zero.** **Stop.** Name the feedback items the classifier listed and wait. A standing marker never means the user agreed; it means they have not looked, and an ACCEPT acted on unread is a change nobody approved.
- **`UNACKNOWLEDGED: 0`.** Every decision is acknowledged. Report that, then continue with the work that was waiting: for `/tackle-pr-comment`, Step 8 implements the ACCEPTs and Step 9 writes the commit message after the checks pass.

## Step 4: Finalizing a pending stub

When Step 3 printed a stub, read `~/.claude/skills/answers-ready/finalize-stub.md` and follow it. It owns the marker checks, the paused resume, the fold, and the banner removal, on a terminal wave too.
