---
name: commit-msg
version: 2026.12.02@ee48e91
description: Create a commit message file in .claude-work/commit-msgs/. Every call creates a new file. Focuses on WHY not WHAT. The diff already shows what changed. User reviews and commits manually.
argument-hint: '[--path <path>]... [--patch <file>]... <description>'
allowed-tools: Read, Write, AskUserQuestion, Bash(git diff *), Bash(git hash-object *), Bash(*/skills/commit-msg/commit-scope.sh *), Bash(*/skills/issue-context/target-path.sh *), Bash(*/skills/prose-style/check-prose.sh *), Bash(*/skills/issue-context/skill-version.sh *)
---

# Commit Message

Create a commit message file in `.claude-work/`. You write the message. The user commits.

**Input:** $ARGUMENTS (optional scope flags, then a short description for the filename)

## Output format rule (read before writing anything)

**Every paragraph in the body is ONE continuous line.** No line breaks at 72, 80, or any fixed column. Use line breaks only for structural separation: between paragraphs, around lists and code blocks. This overrides your default instinct to wrap. See `/prose-style`.

## Core Principle

Focus on **WHY**, not **WHAT**. The git diff already shows what changed. The commit message explains the motivation, the problem being solved, and the benefits. Message depth should scale with the cognitive load of the change. Not every commit needs a body or Benefits section.

Always create a new file. Never edit an existing one. `target-path.sh` guarantees a unique filename, so old files stay on disk as history. Two invocations with no commit between them produce two files, and the user picks one.

## Step 0: Check the Scope (scope flags only)

A scope is a set of whole paths (`--path`) and patch files (`--patch`) that holds one part of a dirty tree. Give each one relative to the repository root, or absolute. With no flag, skip this step. With flags, run the scope script before you resolve the target path, with the flags in the order the caller gave them:

```bash
~/.claude/skills/commit-msg/commit-scope.sh --path "<path>" --patch "<file>"
```

Its stdout is the effective diff. On an error (J001 to J005), give the user the stderr line and stop: write no file. Run it again with `--record` first in the arguments to get the scope record: one `# scope:` line for each flag.

## Complexity Assessment

Before writing, assess the change and pick a tier. The heuristic: if you can't articulate a "why" that isn't just restating the subject, it's trivial. If the "why" fits in two sentences without needing to list outcomes, it's moderate.

**Trivial**: subject line only. Use for: CHANGELOG / docs-only updates, renaming / moving files, bumping versions or dependencies, deleting dead code, fixing typos.

**Moderate**: subject + 1-2 sentence body. Use for: bug fixes, small refactors, config changes with non-obvious motivation. The body explains why.

**Substantial**: subject + body + Benefits list. Use for: new features or capabilities, architectural changes, multi-file behavioral changes, performance improvements, security fixes.

## Capture the Actual Change Set

With a scope, the stdout of Step 0 is the effective diff: skip this section, and ask no question. A change outside the scope is not part of the message. Never name a patch file in the message.

With no scope, run these two commands as parallel tool calls. They are independent.

```bash
git diff --stat
```

```bash
git diff --cached --stat
```

Read the result by what printed output:

- **Neither printed output.** The tree has no staged or unstaged change. Say so and write no file. An untracked file prints in neither command, so also tell the user to stage it, or to pass `--path` to describe it.
- **One printed output.** Run the matching full diff (`git diff` for unstaged, `git diff --cached` for staged) and use it as the single source of truth.
- **Both printed output.** Use `AskUserQuestion`: header `Diff scope`, question `Both staged and unstaged changes exist. Which set should the commit message describe?`, options `Staged only` (`git diff --cached`) and `Both staged and unstaged` (`git diff HEAD`). Run only the chosen full diff. When HEAD does not exist yet, run `git diff "$(git hash-object -t tree /dev/null)"` in place of `git diff HEAD`. It compares the working tree to an empty tree, so it shows the net change and not a staged edit that an unstaged edit replaces. When the chosen diff is empty, say so and write no file.

**Gate** (a hard checkpoint — must be satisfied, not a suggestion): **exclude already-committed topics.** Use the effective diff output as the single source of truth for what changed. If a change, fix, or decision was discussed in the conversation but does NOT appear in the effective diff, it is not part of this change set. Exclude it from this message. The message describes ONLY the changes visible in THIS diff.

## Resolve the Target Path

Resolve the path only after the effective diff holds a change. A clean tree, and a chosen diff with no output, stop before this section, so they leave no file. Run the path helper, with the description only (no flags):

```bash
~/.claude/skills/issue-context/target-path.sh --type commit-msgs --description "<description>"
```

Use the stdout as the full absolute file path. The path is unique and its directory exists, so write the file directly to it. See `/issue-context` for the full contract.

## File Format

Files use `.txt` extension (not `.md`).

With a scope, the file starts with the scope record of Step 0, as the script printed it, then the first line. With no scope, the file has no `# scope:` line.

### First Line (all tiers)

`[type] <summary>`: imperative mood, no period, under 72 characters.

Types: `feat`, `fix`, `refactor`, `test`, `docs`, `chore`, `perf`, `style`

### Trivial

```text
[docs] Add changelog entry for auto-assign feature

Generated by /commit-msg v<VERSION> • https://github.com/couimet/my-claude-skills
```

### Moderate

```text
[fix] Prevent duplicate webhook delivery on retry

The retry logic was not checking idempotency keys, causing downstream services to process the same event twice when the initial response timed out.

Generated by /commit-msg v<VERSION> • https://github.com/couimet/my-claude-skills
```

### Substantial

```text
[refactor] Separate dist/ and out/ to follow VSCode conventions

Prevents "Cannot find module" errors by separating development and production builds.
Following official conventions eliminates conflicts where tsc could overwrite esbuild's bundle.

Benefits:
- Impossible for tsc --watch to interfere with packaging
- Standard convention matching VSCode templates

Generated by /commit-msg v<VERSION> • https://github.com/couimet/my-claude-skills
```

### Footer

Every commit message file must end with a footer line identifying the skill that generated it. Fill `<VERSION>` from:

```bash
~/.claude/skills/issue-context/skill-version.sh commit-msg
```

```text

Generated by /commit-msg v<VERSION> • https://github.com/couimet/my-claude-skills
```

This footer replaces the default `Co-Authored-By: Claude <noreply@anthropic.com>` line — do not add the `Co-Authored-By` trailer. The skill footer is the sole attribution.

### Rules

1. **No file lists in prose.** Do not enumerate files in the body.
2. **Body length**: 1 line (trivial), 1-2 lines (moderate), under 15 lines (substantial). The subject line does not count toward the body line budget.
3. **Keep the working issue link in the PR description only.** `/finish-issue` adds the `Closes` link there. That is the single source of truth for issue linkage. Repeating it in commit messages is redundant noise.
4. **Other issue/PR references are fine** when they add context (e.g., "fixes regression from `https://github.com/.../pull/42`"). Include them.
5. **Plain text, no Markdown formatting.** Do not use bold, italics, or headings. Use a hyphen and a space for each list item.

Formatting: see `/prose-style` for hard-wrap and GitHub-reference rules.

## Process

1. Capture the actual change set (see "Capture the Actual Change Set" above)
2. Assess the change complexity (trivial, moderate, or substantial)
3. Write the file using the matching tier format
4. **Self-check against the Gate.** Confirm each item in the message relates to a change in the effective diff, and remove any item that does not. Keep the motivation that names the production problem, because the diff shows the fix and not the problem (see the Gate under Capture the Actual Change Set).
5. **Run the prose checker.** Run `check-prose.sh` on the file you just wrote and fix every line it names. See `/prose-style` Rule 1.
   Also verify the complete skill footer contract: the footer is the very last line of the file, is separated from the preceding content by exactly one blank line, contains no `Co-Authored-By` trailer anywhere in the file, and the version matches what `skill-version.sh commit-msg` printed.
6. Print the absolute filepath in terminal
7. Do NOT run `git commit`. The user reviews and commits manually. When the file holds a scope line, print no commit command: a plain `git commit` stages no scope. Tell the user to run `/commit-plan`, whose line does.
