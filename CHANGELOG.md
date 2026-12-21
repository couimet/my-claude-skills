# Changelog

<!-- markdownlint-disable MD024 -->

All notable changes to this project will be documented in this file.

This project uses [Calendar Versioning](https://calver.org/) with the format `YYYY.0M.0D` (e.g., `2026.02.24`). When multiple versions land on the same day, a micro suffix is appended: `2026.02.24.2`, `2026.02.24.3`, etc.

Entries are organized using [Keep a Changelog](https://keepachangelog.com/) categories: **Added**, **Changed**, **Deprecated**, **Removed**, **Fixed**, **Security**. Not every release uses every category — include only the ones that apply.

Contributors are encouraged to add a changelog entry with their PR, but it's not required. CI will nudge you with a non-blocking reminder if CHANGELOG.md wasn't modified.

## 2026.12.14

### Changed

- `/tackle-pr-comment` implements the accepted feedback first and creates the commit message after the project's checks pass, so a run no longer asks about a commit message up front ([issues/328](https://github.com/couimet/my-claude-skills/issues/328))
- `/commit-msg` records a hash of each patch file in a `# scope: blob` line. `/commit-plan` holds a message whose patch changed after the message as `held: changed`, and each printed line tests every hash before it stages anything, so a changed patch leaves the index as it was. `/tackle-pr-comment` writes its patch files with `make-patch.sh`, which ignores a textconv driver, an external diff, color, and the `diff.noprefix` and `diff.context` settings, accepts a `./` or `..` name, and gives the patch of a staged deletion. For a scoped message, `/commit-msg` prints no plain commit command and names `/commit-plan`, because a plain commit does not stage the scope. `/commit-plan` also plans the scoped message of a session that has no session file, from the folder of the `CLAUDE_WORK_FOLDER` marker of the working tree, else of the branch. When two pending messages of one folder take the same path, it takes the newer one and lists the older one as `held: superseded`, and no longer stops with U005. A message with the older `# scope: patch` line plans as before ([issues/328](https://github.com/couimet/my-claude-skills/issues/328))

## 2026.12.02

### Changed

- `/g2q` resolves each wave-file path itself instead of loading `/question` for `--format-only`, which removes a skill load from every grill ([issues/297](https://github.com/couimet/my-claude-skills/issues/297))
- `/commit-msg` reads `git diff --stat` and `git diff --cached --stat` first and reads one full diff at most. It writes no file when the tree has no changes or when the chosen diff is empty, and it reads a combined diff on a branch that has no HEAD commit yet ([issues/297](https://github.com/couimet/my-claude-skills/issues/297))
- `/finish-issue` reads the log, the stat, the plan, and the breadcrumbs first. It reads a targeted diff only for a file those sources do not explain or for a behavioral claim they do not show. It uses one report template for both branch modes ([issues/297](https://github.com/couimet/my-claude-skills/issues/297))
- `/answers-ready` finds the pending stub that belongs to an answered wave, so an answer to any wave of a grill still finalizes the working document. Every wave carries its grill identity on the first line, and the identity names the grill's first wave. A stub whose banner names that wave therefore matches even when the wave carries no identity line, and a pending stub never matches another grill of the same topic. A pending stub carries a shape marker, so a finalized `--scratchpad` plan keeps its step block, its `pending` statuses, and `finish_issue_on_complete: true`. It loads `finalize-stub.md` only when that stub exists, so the common path reads less ([issues/297](https://github.com/couimet/my-claude-skills/issues/297))
- `/concise-output` and its `/asd-ste100` wiring are removed, because the Simplified Technical English rule now lives in the global configuration. `/prose-style` keeps one rule: keep every fact, every hedge, every code block, and every URL when you tighten the prose ([issues/297](https://github.com/couimet/my-claude-skills/issues/297))
- The descriptions of seven foundation skills are shorter and state only the trigger, which lowers the cost every session pays ([issues/297](https://github.com/couimet/my-claude-skills/issues/297))
- `/file-placement` no longer routes permanent documentation to `docs/`. It routes a skill's working files only, so a skill never picks a documentation folder for another project ([issues/297](https://github.com/couimet/my-claude-skills/issues/297))
- `check-prose.sh` adds three codes: P006 for a filler or marketing phrase, P007 for an em dash, and P008 for a mid-stream self-correction phrase. A URL and an inline code span are exempt, because the writer must keep both unchanged. A `prose-check: skip` front-matter line suppresses every finding below the block, and `/draft-issue` writes it on an import so the imported body stays verbatim. The writing skills no longer point at `/pre-write`, which stays an auto-consulted foundation skill ([issues/297](https://github.com/couimet/my-claude-skills/issues/297))
- `/tackle-pr-comment` gains a `tackle-pr-comment-hook` point, so a project can add its own analysis rules. The hook check resolves across every skill directory, not only the project's. The repository rule about new CHANGELOG entries moves out of the portable skill ([issues/297](https://github.com/couimet/my-claude-skills/issues/297))
- The `/question-format` rationale moves to ADR 007, and the skill keeps every rule ([issues/297](https://github.com/couimet/my-claude-skills/issues/297))

## 2026.11.18

### Added

- `/save-prompt` takes `--folder <absolute folder>`, which saves the prompt in that folder and still reads the text from the transcript, so no model copies it. With `--folder`, the script reads no session file, so it also works in a session that has no work folder. A relative or missing folder stops with M002, and `--folder` with `--from stdin` stops with M001. A call with no `--folder` works as before ([issues/324](https://github.com/couimet/my-claude-skills/issues/324))

## 2026.11.11.2

### Added

- `/commit-plan` prints one commit line for each pending scoped message of the live Claude sessions in the working tree, in order, so the work of several sessions lands as one commit each. It holds a session that is not idle (`held: busy`), skips a message that is already committed, holds a message that is only partly committed, and stops when two messages take the same path or the same hunk. It runs the full plan in a temporary index first, so the real index does not change. It never stages and never commits: you run each line. A project can leave out paths and print its own lines first with a `/commit-plan-hook` skill ([issues/322](https://github.com/couimet/my-claude-skills/issues/322))

### Changed

- `/commit-msg` takes `--path <path>` and `--patch <file>`, which describe one part of a dirty tree before you stage it, and asks no "Staged only" question. A path with no change or with a glob character, a missing or empty patch, or a file in a path and in a patch stops the run, and no file is written. The message file records the scope in `# scope:` lines, and the printed command is `git -c core.commentChar='#' commit --cleanup=strip -F <file>`, which drops them. A call with no flag works as before ([issues/321](https://github.com/couimet/my-claude-skills/issues/321))

## 2026.11.11.1

### Fixed

- `/create-github-issue` and `/create-jira-issue` delete their issue files (the body and title files, or the payload file) after a clean run, so a repository that tracks its notes folder no longer commits them. A run that does not end clean keeps its files and prints their paths, so you can retry or fix the ticket by hand ([issues/318](https://github.com/couimet/my-claude-skills/issues/318))

## 2026.11.11

### Added

- `/save-prompt` saves a prompt verbatim in the `prompts/` folder of the work folder. It reads the text from the session transcript, so no model copies it, and only the owner can read the saved file. Say "save this prompt verbatim", or type a bare `/save-prompt` after a long prompt. `--kind next` marks a prompt for a later session, and a project can add its own steps in a `/save-prompt-hook` skill ([issues/315](https://github.com/couimet/my-claude-skills/issues/315))
- `/resume-agent` takes `--next`, which gives a session a cleared conversation for its next prompt: an ended session as with `--clear`, and an idle running session after `claude stop`. A busy session is refused ([issues/315](https://github.com/couimet/my-claude-skills/issues/315))

### Changed

- `/launch-agent` saves each launch prompt as `prompts/<stamp>-launch.txt`, also the first one. The oldest launch file is the first prompt of the folder. Existing `prompt-new-agent-launch.txt` files stay where they are, and a relaunch still sees them as the newest prompt until `prompts/` holds one ([issues/315](https://github.com/couimet/my-claude-skills/issues/315))

## 2026.11.04

### Added

- `/resume-agent` takes `--prompt-file <path>`. When `install.sh` installed the session hook in `~/.claude/settings.json`, an ended session wakes with the prompt as its first message, so you send nothing after the call. In each other case (a plugin install, hooks turned off, managed settings, or a running session), the output tells you to send the prompt when the session is idle ([issues/312](https://github.com/couimet/my-claude-skills/issues/312))
- `/resume-agent` takes `--clear`, which wakes an ended session with a cleared conversation and keeps its job, its name, and its work folder. Use it between review cycles ([issues/312](https://github.com/couimet/my-claude-skills/issues/312))
- `resume-agent.sh --attach <folder>`, typed in a terminal, wakes the session and opens it in that terminal ([issues/312](https://github.com/couimet/my-claude-skills/issues/312))

### Changed

- After it wakes a session with no prompt sent on the restart, `/resume-agent` waits up to 60 seconds for the session to be idle before it reports the status, so a normal wake gives `Status: idle`, not `busy` or `unknown` ([issues/312](https://github.com/couimet/my-claude-skills/issues/312))
- The session hook also checks a new session at its start. A session that runs under the name of another folder gets a warning before its first prompt ([issues/312](https://github.com/couimet/my-claude-skills/issues/312))
- The file of a session under `~/.my-claude-skills/sessions/` carries the name of its folder, not the name of the job ([issues/312](https://github.com/couimet/my-claude-skills/issues/312))
- On success, the path helper of the working files writes one summary line for the files it sweeps, not one line for each file. Pass `--verbose` to see each file ([issues/312](https://github.com/couimet/my-claude-skills/issues/312))

### Fixed

- A background session that moved to another folder keeps that folder after a resume or a `/clear`. The old folder is free again: `/launch-agent` takes it with no `--take-over`, and `/find-agent` shows `moved`. While the live session file of the job still names the old folder, the job holds it, and `/launch-agent` names the older files and `--take-over` ([issues/312](https://github.com/couimet/my-claude-skills/issues/312))
- A retired session whose transcript Claude Code deleted shows as `gone`, so `/resume-agent` and `/find-agent` no longer advise an attach to an empty conversation ([issues/312](https://github.com/couimet/my-claude-skills/issues/312))

## 2026.11.02

### Added

- `install.sh` prints `my-claude-skills version: <CalVer>@<sha>` before it links the skills, so you can see which version you installed. The stamp workflow writes the same value into `install.sh` as into the `version:` field of each skill. `--help` and `--uninstall-hooks` print no version line ([issues/310](https://github.com/couimet/my-claude-skills/issues/310))

## 2026.11.01

### Fixed

- `/find-agent`, `/resume-agent`, and `/launch-agent` now find a session that holds a work folder through the `CLAUDE_WORK_FOLDER` marker of its worktree, with no session file. `/resume-agent` restarts such a session in its worktree when it ended, in place of a refusal. With no session for the folder, the advice names both `/launch-agent` and `/set-work-folder` in a session that runs where the work runs. A `--take-over` of such a session refuses (S008, L008), because it cannot remove the claim of the marker. An ended interactive session is still not found: Claude Code does not list it ([issues/308](https://github.com/couimet/my-claude-skills/issues/308))

## 2026.10.28

### Added

- New `/find-agent [<folder>]` says which session holds a work folder, or what this session holds, and prints the next command: `/launch-agent`, `/resume-agent`, `claude attach`, or `/rename-agent` in the holder. It lists each holder with its state and name, and it changes nothing ([issues/306](https://github.com/couimet/my-claude-skills/issues/306))
- New `/rename-agent [name]` gives this session its folder name, or the name you give, at your next prompt, in place of a typed `/rename`. It renames only this session. A name that you give works in a session with no work folder too ([issues/306](https://github.com/couimet/my-claude-skills/issues/306))
- The session hook now runs at each prompt and keeps the session name equal to its folder name. After a new AI title, the session gets its folder name back. A name that you chose stays, and you get one warning with the fix: `/launch-agent` of the folder with that name, or `/rename-agent`. Run `install.sh` again to add the new event to `~/.claude/settings.json`; the plugin adds it for you ([issues/306](https://github.com/couimet/my-claude-skills/issues/306))

### Changed

- `/resume-agent` no longer wakes an ended session when this session holds the same folder, which made two sessions in one folder. It stops with R009, changes nothing, and gives the two choices: keep this session, or move this session off the folder and then wake the earlier one ([issues/306](https://github.com/couimet/my-claude-skills/issues/306))
- When another session holds the folder, `/launch-agent` (L007) gives the command that fits that session, such as `claude attach` or `/rename-agent` in it, not always `/resume-agent`. `/resume-agent` says when this session is the only one that holds the folder ([issues/306](https://github.com/couimet/my-claude-skills/issues/306))
- With the session hook, a session that `/set-work-folder` binds also gets the folder name as its session name at its next prompt ([issues/306](https://github.com/couimet/my-claude-skills/issues/306))

### Fixed

- After a restart, `/resume-agent` no longer gives the `/rename` prompt as the session name. It waits up to 15 seconds for the folder name, and gives `Name: not loaded yet` when the name is not there yet ([issues/302](https://github.com/couimet/my-claude-skills/issues/302))

## 2026.10.22

### Changed

- `/resume-agent` prints its `Rename:` line only when the restarted session does not run under the folder name. Before, it printed the line after each restart ([issues/302](https://github.com/couimet/my-claude-skills/issues/302))

### Fixed

- `/resume-agent` restarts an ended session with a `/rename` to the folder name, so the session keeps that name. Before, a session that got its name only from a typed `/rename` woke with an automatic name, a later AI title replaced it, and a message sent to the folder name did not reach it ([issues/302](https://github.com/couimet/my-claude-skills/issues/302))

- `/resume-agent` no longer restarts a session whose transcript Claude Code deleted, which woke as an empty conversation with no history and no name. It now stops with R008 and tells you how to start the work again with `/launch-agent`, and in which directory when the session started outside the repository of the folder. `/launch-agent` no longer suggests `/resume-agent` for such a session: it says that the history is gone and that the earlier prompts and working files are still in the folder ([issues/302](https://github.com/couimet/my-claude-skills/issues/302))

## 2026.10.20.1

### Fixed

- The prose check of `/prose-style` no longer reports false findings in a tilde fenced block (`~~~`). It exempts a tilde block from every rule, the same as a backtick block. A fence closes only on a run of the same character that is at least as long as the opening run, with nothing after it but spaces. So a `~~~python` line inside a tilde block no longer closes the block early, and a backtick block inside a `~~~markdown` paste block no longer closes the paste block ([issues/301](https://github.com/couimet/my-claude-skills/issues/301))

## 2026.10.20

### Fixed

- The answers of a questions file no longer lose text after the letter. An answer can name several letters, such as `A, C`, and the extractor prints each letter with its option text. Text after the letters, such as a reason after `;`, prints on its own line under the answer. When several letters are followed by text with no `;`, the extractor stops with X008, because the text can be one more choice. `/question-format` and `/g2q` describe the new forms ([issues/299](https://github.com/couimet/my-claude-skills/issues/299))

## 2026.10.18

### Added

- A Claude Code hook keeps the work folder of a session after `/clear`, also for an interactive session, and tells a resumed session when another session holds its folder. The plugin installs it. `install.sh` asks before it adds it to `~/.claude/settings.json`, keeps a backup, and takes `--no-hooks` and `--uninstall-hooks`. It adds no entry whose script cannot run, and it refuses to run from a linked git worktree. The README gives the entry for a user of `npx skills`. ([issues/296](https://github.com/couimet/my-claude-skills/issues/296))

- `folder-sessions.sh` in issue-context lists the sessions that claim a work folder, with a state for each one: `running`, `retired` (listed with no process), or `ended`. It finds a session after a `/clear` through its job id. `/resume-agent`, `/launch-agent`, and `/set-work-folder` use it, and a skill in another repository can call it instead of its own liveness check. ([issues/295](https://github.com/couimet/my-claude-skills/issues/295))

### Changed

- `/set-work-folder` and `/launch-agent` refuse a folder that another running or retired session holds, and name the `/resume-agent` command for that session. `--take-over` claims the folder anyway, removes the session file of the other session, and gives its `claude stop` command. `/launch-agent --bg` also refuses the folder of the session that runs it. ([issues/295](https://github.com/couimet/my-claude-skills/issues/295))
- `/resume-agent` restarts an ended session in its launch directory, so a Bash `cd` or a `/clear` in the session no longer moves the restart to a subfolder. It restarts nothing for a retired session and gives the `claude attach` command, which wakes it with no copy. After a restart it prints a `Rename:` line, names each other job record with the same name and its `claude rm` command, and leaves out the `Open:` line when the agent view could open the wrong record. ([issues/295](https://github.com/couimet/my-claude-skills/issues/295))
- `/launch-agent` takes each flag before the folder: `/launch-agent [--bg] [--take-over] <folder> <prompt>`, the same order as `/set-work-folder --take-over <folder>`. The old order, `<folder> --bg`, stops with an error that gives the new form, and a word after the folder is always prompt text. ([issues/295](https://github.com/couimet/my-claude-skills/issues/295))

### Fixed

- A background session keeps its work folder after a `/clear`, so a note written after the `/clear` goes to the same folder as before. ([issues/292](https://github.com/couimet/my-claude-skills/issues/292))
- `/resume-agent` finds a running session after a `/clear` and no longer starts a copy of it. ([issues/295](https://github.com/couimet/my-claude-skills/issues/295))
- `/resume-agent` skips a transcript line that is not JSON when it reads the start directory of a session. ([issues/294](https://github.com/couimet/my-claude-skills/issues/294))

## 2026.10.16

### Changed

- `target-path.sh` takes `--folder <absolute directory>` to reserve a working file in another existing folder, such as the folder of another session that receives a handoff note. The file gets the same name format, order, and reservation as a file in the folder of the current session. The script never creates the folder, so a wrong path stops with T106 and writes nothing. ([issues/291](https://github.com/couimet/my-claude-skills/issues/291))

## 2026.10.13.1

### Added

- `/fork-side-item <claim>` moves a side item, such as a defect or a docs gap found outside the current task, to its own `side-<slug>` folder and starts a background worker that owns it. The worker files a ticket, adds to an existing one, sends a message, or drops the item, then records the outcome in the folder. `/fork-side-item list` shows each side folder and its state. A project adds its own rules with a `fork-side-item-hook` skill. ([issues/287](https://github.com/couimet/my-claude-skills/issues/287))
- `/resume-agent <folder>` makes the session of a topic folder run again under its name, so the next round of work goes to the session that holds the earlier rounds. No shell command is necessary: open the session from the agent view by its name, or use the `claude attach` command it prints. It says whether the session waits at its prompt or for a permission answer, and it names any copy that shares the name. `/launch-agent` and `/fork-side-item` point to it when a folder already has a session. ([issues/289](https://github.com/couimet/my-claude-skills/issues/289))

### Changed

- A repository can now require a session folder in each session. A `CLAUDE_WORK_FOLDER` whose only line is `{"mode": "require-override"}` makes a working-file write with no session folder stop and name the fix, `/set-work-folder <absolute folder>`, so no note or questions file goes to the wrong folder. ([issues/285](https://github.com/couimet/my-claude-skills/issues/285))
- Claude can now start `/launch-agent`, and it passes `--bg` when it starts the skill with no request from you. A new `launchAgentMaxDepth` setting, 2 by default, stops a chain of background agents that start agents. ([issues/287](https://github.com/couimet/my-claude-skills/issues/287))
- `/launch-agent` names a later launch prompt `prompt-new-agent-launch.txt.update-<stamp>.txt`, so the first prompt lists first and the later ones follow in stamp order in every file explorer. Existing files keep their names, and a repeat of the newest prompt still writes nothing. ([issues/288](https://github.com/couimet/my-claude-skills/issues/288))

## 2026.10.13

### Added

- `/create-jira-issue <path> --expect-sha256 <hex>` refuses to file a draft that changed after its review. Pass the `SHA256:` value that a review tool, such as the `ticket-writing` plugin's draft mode, printed for the approved text. A mismatch stops before anything is filed. When the hashes match, the skill files the approved text as it is, and stops when a local path in the draft would force a change. ([issues/274](https://github.com/couimet/my-claude-skills/issues/274))

### Changed

- `/create-jira-issue` now reads each new ticket back and reports any difference between the stored title and description and the draft. ([issues/274](https://github.com/couimet/my-claude-skills/issues/274))

- `/create-jira-issue` now finds the required fields of the project and issue type before the payload review, and asks you to pick a value for each one the draft does not set. A missing required field no longer costs a failed create. ([issues/274](https://github.com/couimet/my-claude-skills/issues/274))
- A draft can set Jira fields by display name in a new `jira-fields` front-matter map, for example `Components: Billing`. `/create-jira-issue` resolves each name and value, and stops with the allowed names or values when one does not match. ([issues/274](https://github.com/couimet/my-claude-skills/issues/274))
- `/create-jira-issue` now files `- [ ]` and `- [x]` lines as Jira checkboxes, not as escaped text, and checks the stored description after the create. ([issues/274](https://github.com/couimet/my-claude-skills/issues/274))
- `/create-github-issue` and `/create-jira-issue` now ask whether to inline or remove each reference to a local-only file, such as an absolute path or a file the repository does not track, before filing. Each change prints under a `Changed local file references:` heading. ([issues/274](https://github.com/couimet/my-claude-skills/issues/274))
- `/draft-issue` no longer asks about machine fields on every draft. It infers a target repository or a dependency from the draft text and asks only when it finds one. When every field keeps its default, the report says so. ([issues/284](https://github.com/couimet/my-claude-skills/issues/284))

## 2026.10.05

### Fixed

- `/launch-agent --bg` now prints the bare job id in its `Job:` and `Attach:` lines, so the attach command works as printed. When the launch output has a shape it cannot read, it stops with L004, says the agent already runs, and shows the output, in place of a wrong attach command. It never tells you to launch again in that case, because a relaunch starts a second agent. ([issues/282](https://github.com/couimet/my-claude-skills/issues/282))

## 2026.10.01

### Fixed

- The prose check in `/prose-style` no longer reports a hard wrap on each field of a `/draft-issue` front-matter block, or on a header block of `**Key:** value` lines. A wrapped paragraph below the front matter, or after a bold label, is still reported. ([issues/275](https://github.com/couimet/my-claude-skills/issues/275))
- A `/g2q` terminal wave, which holds only retired questions, now passes its own validation, and `/answers-ready` reports it as a completed grill instead of an error. `/question-format` now shows retired questions in the one shape the reader accepts: a `Retired:` heading over one list item per question, like `Held:`. ([issues/276](https://github.com/couimet/my-claude-skills/issues/276))

## 2026.09.28

### Added

- `/launch-agent` takes a short folder name from any repository. Set `launchAgentDefaultFolder` in `~/.my-claude-skills/settings.json` to the absolute directory that holds your topic folders, and `/launch-agent my-topic` lands there even from a session in a code repository. A relative value, a missing directory, or a settings file that cannot be read is refused before anything is written. ([issues/278](https://github.com/couimet/my-claude-skills/issues/278))

### Changed

- `/launch-agent` sets the topic up in the session you are in by default. Pass `--bg` to start a background agent instead. ([issues/278](https://github.com/couimet/my-claude-skills/issues/278))
- `/launch-agent` no longer refuses a prompt that holds a URL, a path, or a slash command. The prompt now reaches the script unchanged, apostrophes included, so a launch no longer needs retries. ([issues/278](https://github.com/couimet/my-claude-skills/issues/278))
- `/launch-agent` reminds you to type `/rename <folder name>` when it sets the topic up in this session, once at launch and once at the first pause. Claude Code gives a skill no way to rename a session itself. ([issues/278](https://github.com/couimet/my-claude-skills/issues/278))
- `/launch-agent` keeps the first prompt of a topic in `prompt-new-agent-launch.txt`. Each later launch into the same folder adds a dated `prompt-new-agent-launch.update-<stamp>.txt` file, and a launch that repeats the newest prompt adds nothing. A saved prompt is never renamed or rewritten, so the first prompt stays where readers and tools look for it. ([issues/278](https://github.com/couimet/my-claude-skills/issues/278))
- Only you can start `/launch-agent`, by typing it. Claude no longer starts it on its own, so a session cannot launch into a topic folder without your request. ([issues/278](https://github.com/couimet/my-claude-skills/issues/278))

### Removed

- The `--name` and `--here` options of `/launch-agent`. The name is always the folder name, and the in-session mode that `--here` selected is now the default. A call that still passes either option fails with a message that says what to use instead. ([issues/278](https://github.com/couimet/my-claude-skills/issues/278))

## 2026.09.25

### Changed

- `/set-work-folder` tells you when a change leaves working files behind. Every reader looks only in the folder that wins, so notes, questions, and plan pointers under the previous folder stop being found the moment you set or clear a folder. The script now says how many files stay, where they are, and where readers look now. It moves nothing. ([issues/272](https://github.com/couimet/my-claude-skills/issues/272))
- `/answers-ready` names the folder that holds questions hidden by a work folder. When it finds no questions where it looks, it now also says which outranked folder still holds questions files, so an open wave is not lost for days. ([issues/272](https://github.com/couimet/my-claude-skills/issues/272))

### Fixed

- A work folder set by `/set-work-folder` or `/launch-agent` no longer gets its own `.gitignore`. The first working file written there created one holding the `.claude-work/` line, which protects nothing in a folder outside `.claude-work`. ([issues/272](https://github.com/couimet/my-claude-skills/issues/272))

## 2026.09.21

### Added

- An answer in a `/question` file can run to several paragraphs. The `ANNN:` line you edit opens the answer, a `</ANNN>` line closes it, and everything between the two is read back. Before this the line was the unit, so the second line of a reason reached nothing. ([issues/259](https://github.com/couimet/my-claude-skills/issues/259))
- `/answers-ready` tells Claude your answers are in. Send it with a path, or send it alone and it finds the right grill when several are open. A script collects the answers, so nothing reads the questions file itself. Every questions file now ends with the exact line to send. ([issues/259](https://github.com/couimet/my-claude-skills/issues/259))

### Changed

- No unreviewed recommendation reaches a plan. A `[RECOMMENDED]` marker that still stands means you have not read that answer, and nothing overrides it. The same gate now covers the ACCEPT and IGNORE verdicts `/tackle-pr-comment` writes. A paused grill resumes with its held questions intact. ([issues/259](https://github.com/couimet/my-claude-skills/issues/259))
- The skills print and write less. `/start-issue` and `/tackle-pr-comment` print a receipt instead of a briefing, and they no longer write a draft plan before grilling it. A script now checks a generated file, so a skill no longer reads its own output back three times. ([issues/259](https://github.com/couimet/my-claude-skills/issues/259))
- The skills you use most load far less instruction. `/g2q` and `/question` each pulled in the other's whole body, and the questions-file format now has its own home. `/issue-context` carried the design of eight scripts into every session that wrote a working file, and the rest moved to a second contract. Measured over a week of real use, `/note` reads 48 percent less per invocation, `/g2q` and `/question` 36 percent less, and `/start-issue` 24 percent less. ([issues/259](https://github.com/couimet/my-claude-skills/issues/259))

### Fixed

- `/answers-ready` accepts the working document that `/tackle-pr-comment` tells you to send. The command failed with "no answers found", which describes an empty questions file and not the wrong kind of file. The gate it broke is the one that refuses to implement an ACCEPT you have not read. ([issues/259](https://github.com/couimet/my-claude-skills/issues/259))
- A fully answered questions file no longer shows as unanswered. The check counted the `[RECOMMENDED]` marker anywhere in the file, so any wave that discussed the convention reported a question nobody left open. Two answered files stayed on that list for four days. ([issues/259](https://github.com/couimet/my-claude-skills/issues/259))

## 2026.09.16

### Added

- `/launch-agent <folder> <task prompt>` starts a background agent with everything already in place: the topic folder exists, the launch prompt is saved inside it, the job carries a name you can find it by, and the agent points its own working files at that folder as its first action. Doing this by hand took four steps, and the ones that got forgotten were found out later, as a job named after nothing or a launch prompt that scrolled away. Name the folder with a slug to put it at your repository root, or with an absolute path to put it anywhere. Add `--here` when the work is yours to do now. It sets the folder and the prompt up the same way and starts no agent, so the session you called from becomes the session pointed at the folder. Reach for it above all when you invoke the skill from a session you started for the purpose: the default then leaves two rows in `claude agents`, the session that ran the skill and the agent it dispatched, and only the second one holds the work. ([issues/269](https://github.com/couimet/my-claude-skills/issues/269))
- `/launch-agent` refuses the mistakes that are only visible later. A slug that nearly matches a folder you already have is refused by name, so `agent-launch-skill` does not quietly become a second topic beside `agent_launch_skill`. A prompt that looks like a file path and names no readable file is refused too, rather than launching an agent whose whole prompt is the typo. An absolute path is read as deliberate and skips the near-match refusal, which is how you get past a refusal you meant. It does not skip the prompt refusal, which judges the prompt rather than the folder. ([issues/269](https://github.com/couimet/my-claude-skills/issues/269))
- `/launch-agent` keeps every launch prompt. The prompt is saved to `prompt-new-agent-launch.txt` in the folder before the agent starts, so it is there even when the launch fails, and a prompt already at that name is archived under its own timestamp first. ([issues/269](https://github.com/couimet/my-claude-skills/issues/269))
- `/launch-agent` takes a file path in place of the prompt when the prompt is long: a single argument naming a readable file contributes that file's content, which pairs with saving the prompt as a `/note` first. ([issues/269](https://github.com/couimet/my-claude-skills/issues/269))

### Fixed

- Your working folders stop collecting empty files, and a skill that looks for "the most recent" working file no longer picks one of them up. Resolving a path reserves it as an empty file, so two calls can never be handed the same name, and until now nothing removed a reservation whose caller decided not to write after all. The leftovers stayed for good. Worse, a reservation carries the newest timestamp of anything in its folder, so `/g2q` resuming a grill and `/rebase-issue` looking for a PR description could each select one and read it as empty. Any skill that writes a working file now clears these leftovers from the folder as it goes, ten minutes after they are abandoned, and both skills skip an empty file when they look for the newest one.

## 2026.09.15

### Added

- `/set-work-folder <folder>` points this session's working files at a folder you choose, instead of letting the current git branch decide where they go. Notes, questions, scratchpads, and commit-message drafts all follow it. This is for repositories organised by topic rather than by branch, where the branch name says nothing about what you are working on and the files end up scattered. `/set-work-folder --clear` removes it, and your files go back to the folder this worktree names if you have set one, and to branch-derived placement if you have not. ([issues/267](https://github.com/couimet/my-claude-skills/issues/267))
- `/set-work-folder --worktree <folder>` does the same thing for a checkout rather than a session, and it lasts until you clear it. It writes a `CLAUDE_WORK_FOLDER` file at the root of the worktree you are in, so a checkout that always belongs to one topic says so once instead of once per session. The file is not gitignored on purpose: it sits in `git status` until you remove it, because a setting that outlives your session is one worth being reminded about. Two worktrees of the same repository can point at different folders, or one at a folder and the other at nothing. `/set-work-folder --clear --worktree` removes it. ([issues/267](https://github.com/couimet/my-claude-skills/issues/267))

### Changed

- A folder you set applies to the whole session, including subagents. An agent launched from your session shares its identity, so a folder it sets moves your files too, and yours moves its. ([issues/267](https://github.com/couimet/my-claude-skills/issues/267))
- A folder you set may live anywhere: any existing directory, in another repository or in none. That is the point of setting one, and it is what lets a topic folder in one checkout collect the work you do from another. A folder that has been deleted is still ignored rather than obeyed. ([issues/267](https://github.com/couimet/my-claude-skills/issues/267))
- Every path resolution now says on stderr which folder it chose, and says when a folder you set was found and not used. Without that line, an ignored setting looked exactly like never having set one. ([issues/267](https://github.com/couimet/my-claude-skills/issues/267))
- Naming a work item explicitly, as `/cleanup-issue 42` does, still resolves that work item's folder rather than the one your session is pointed at. It does follow a worktree's `CLAUDE_WORK_FOLDER`, because that is a standing statement about where a checkout keeps its files rather than a setting made in passing. ([issues/267](https://github.com/couimet/my-claude-skills/issues/267))
- Cleaning up a work item while a worktree folder is set removes the plan pointers and the breadcrumb, and leaves the notes and questions, which sit together for every work item rather than in per-item directories. `/cleanup-issue` now says this at its confirmation prompt and again when it reports what it removed, so a finished cleanup is not read as more than it was. It says it whether or not you have also set a folder for this session, because naming a work item follows the worktree's folder either way, and that is the directory the cleanup reaches. ([issues/267](https://github.com/couimet/my-claude-skills/issues/267))

### Fixed

- `/finish-issue` can find the plan `/start-issue` wrote when you work in a linked git worktree. The pointer between them held a path relative to the project root, while working files live in the main checkout, so in a worktree it named a file that was not there. Both ends use an absolute path now. ([issues/267](https://github.com/couimet/my-claude-skills/issues/267))

## 2026.09.10

### Changed

- Every working file is now named `YYYYMMDD-HHMMSS-NNN-<slug>`, so you can read when a scratchpad, question, commit message, or note was created straight off its name. Previously only `/note` did this and the other four used a `NNNN-` counter, which meant one directory could hold both conventions. The `NNN` counts the files created within one second, starting at `001`, so sorting a directory by name always lists it oldest first, and two files created in the same second never collide no matter what they are called. ([issues/261](https://github.com/couimet/my-claude-skills/issues/261))

### Removed

- The `/auto-number` skill. Nothing calls it any more now that filenames carry a timestamp instead of a counter. Re-running `install.sh` clears the leftover `~/.claude/skills/auto-number` link. ([issues/261](https://github.com/couimet/my-claude-skills/issues/261))

### Fixed

- A working file whose name started with a date no longer breaks numbering for every file created beside it. The old counter read that date as the sequence number, so the next file in that directory got an 8-digit number that looked like a date, was not one, and drifted by one per file. The only escape was renaming the file by hand. ([issues/261](https://github.com/couimet/my-claude-skills/issues/261))
- Notes can no longer be stamped with the wrong day. `/note` used to ask Claude to produce the timestamp itself, which is how notes created in the evening were named with the next day's date and sorted into the wrong order. The filename comes from a script now. ([issues/261](https://github.com/couimet/my-claude-skills/issues/261))
- `install.sh` no longer aborts partway through when `~/.claude/skills/` holds a broken link, which happens after you move or rename your checkout. It relinks the skill and continues, so the skills after it in the run still get installed. Broken links pointing outside your checkout are left alone. ([issues/261](https://github.com/couimet/my-claude-skills/issues/261))
- `/start-issue` and `/tackle-pr-comment` no longer fail on the step that creates their draft working file. Both asked the path helper for a working-file type it does not accept, so every run of either skill printed `target-path T100 error: invalid --type 'scratchpad'` before the draft was written. ([issues/252](https://github.com/couimet/my-claude-skills/issues/252))

## 2026.09.08

### Fixed

- Work-item identifiers now resolve to one spelling regardless of how you reach the work item. A Jira-style ticket used to keep its case from a branch name and a bare identifier but was refused outright in a lowercase tracker URL, so one ticket could produce two `.claude-work/` folders and two sets of pointer files. Identifiers shaped like a tracker key are folded to uppercase by default, and a lowercase `/browse/` URL now resolves instead of erroring. ([issues/262](https://github.com/couimet/my-claude-skills/issues/262))

### Added

- `identifierCase` in `~/.my-claude-skills/settings.json` sets the case identifiers are folded to: `upper` (the default), `lower`, or `preserve`. Only tracker-key-shaped identifiers are folded, so numeric GitHub identifiers and free-form branch slugs like `issues/my-feature` are untouched. A slug that happens to take the key shape, `release-2` for instance, is folded too; `preserve` turns folding off. Unlike the other settings keys, leaving this one out changes behavior rather than preserving it, because case-preserving resolution is the defect it closes. ([issues/262](https://github.com/couimet/my-claude-skills/issues/262))

### Changed

- `/cleanup-issue --sweep` matches branches to folders through the same resolver every other skill uses, instead of its own copy of the matching rules. A work-item folder created under an older, differently-cased spelling now shows up in the sweep rather than being quietly treated as current. ([issues/262](https://github.com/couimet/my-claude-skills/issues/262))

## 2026.09.04.1

### Added

- `/create-github-issue` now resolves an optional project-local `/create-github-issue-hook` at its label step. When a project defines the hook, its label requirements (mandatory labels, label catalogs, label-application steps) run before the generic `/label-discovery` offer, which then covers the remaining labels. Projects without the hook get the unchanged vanilla label offer. ([issues/255](https://github.com/couimet/my-claude-skills/issues/255))

## 2026.09.04

### Changed

- The issue-workflow skills no longer hardcode the `issues/` path convention. The work-item path is now configurable through `~/.my-claude-skills/settings.json` (overridable with `MY_CLAUDE_SKILLS_CONFIG`, which holds a full path): `segment` names the folder between the working-directory root and the identifier (an empty value omits it), `branchPatterns` match a branch or PR head in order with capture group one as the identifier, `branchTemplate` builds a branch name from an identifier, and `urlPatterns` pull an identifier from a tracker URL. The defaults reproduce the previous behavior, and every key falls back to its default on a missing or malformed file, so not configuring anything changes nothing. ([issues/248](https://github.com/couimet/my-claude-skills/issues/248))
- `/start-issue` now accepts an issue number or a tracker URL and builds its branch from the configured `branchTemplate`, and key-shaped branches like `PROJ-123-add-config` now place their working files under `.claude-work/issues/PROJ-123/` instead of scattering them at the working-directory root. ([issues/248](https://github.com/couimet/my-claude-skills/issues/248))
- `/cleanup-issue --sweep` orphan detection now covers every identifier `branchPatterns` admits — numeric, key-shaped like `PROJ-123`, or a slug like `rfc-auth` — so a work directory whose branch was renamed or deleted is offered for cleanup instead of being skipped as non-numeric. ([issues/248](https://github.com/couimet/my-claude-skills/issues/248))
- `install.sh` and the README installation section declare `jq` as the first runtime command dependency — the scripts that read the new settings file shell out to it — listed apart from the optional external-skill dependencies. `setup.sh` now installs `shellcheck`, which the contributor prerequisite check already required. ([issues/248](https://github.com/couimet/my-claude-skills/issues/248))

## 2026.09.03

### Added

- New `/create-jira-issue` skill creates a Jira issue through the Atlassian MCP server, sharing a parsing and sanitizing spine with `/create-github-issue` and mirroring a reference ticket's fields when the draft names one in a `like` field. It saves the resolved payload to a `/note` and confirms before creating. ([issues/246](https://github.com/couimet/my-claude-skills/issues/246))
- New `issue-draft-reader` foundation sub-skill owns the reading both issue-creation skills share: input-mode detection, front-matter field lookup, title and body extraction, and stripping ephemeral local-path references. It stops an unstandardized file and routes it through `/draft-issue`. ([issues/246](https://github.com/couimet/my-claude-skills/issues/246))
- New `/draft-issue` skill authors issue drafts in a standardized local format: a YAML-style front-matter block carries the machine fields (target repo or project, issue type, assignee, like ticket, parent, and dependency lists) over a markdown title and body. It scaffolds a draft from a bare title or imports and wraps an existing file, grills the composed draft through `/g2q` until no questions are raised so the content is thorough before it is written, writes the draft as a `/note`, and is the required path any file takes before a creation skill accepts it. ([issues/246](https://github.com/couimet/my-claude-skills/issues/246))

### Changed

- `/create-github-issue` and `/create-jira-issue` now accept a standardized draft or an inline title only. Each reads the draft through `issue-draft-reader`, strips the front-matter header before filing, and reads parent and dependency relationships from explicit `blocked-by` and `is-blocking` fields instead of a natural-language scan. An inline title creates with resolved defaults only. ([issues/246](https://github.com/couimet/my-claude-skills/issues/246))
- `/release-article` writes its cross-repo registration handoff as a standardized draft with a `target-repo` field, so `/create-github-issue` consumes it directly. ([issues/246](https://github.com/couimet/my-claude-skills/issues/246))
- `/create-github-issue` creates without applying labels and prints the repo's classified label groups next to the issue URL so the user applies them on the issue page. ([issues/246](https://github.com/couimet/my-claude-skills/issues/246))
- `/label-discovery` now stops at classifying and printing label groups. It no longer prompts the user to select labels. ([issues/246](https://github.com/couimet/my-claude-skills/issues/246))

## 2026.09.02

### Changed

- `/g2q` emits its questions in dependency waves instead of all at once: each wave is its own numbered questions file that ends with a `Held:` list naming the questions still waiting on answers, and a resume re-grills the same draft in light of the newest wave's answers, retiring questions an answer made moot before emitting the next wave. `/question` documents the trailing held and retired lines and gains an explicit paused state in its report and relay, distinct from a complete run. ([issues/247](https://github.com/couimet/my-claude-skills/issues/247))
- `/start-issue` and `/tackle-pr-comment` treat a paused grill as pending: the pending stub stays pending while the newest wave holds questions, and each finalize step re-runs `/g2q` on the draft between answer rounds, folding every answer from every wave into the working document only when a wave answers with nothing held. ([issues/247](https://github.com/couimet/my-claude-skills/issues/247))

## 2026.08.31

### Changed

- The README installation section and `install.sh` now list the external skill dependencies (`/asd-ste100` from danyuchn/asd-ste100-skill, `/grilling` from mattpocock/skills) with their `npx skills add` install commands for every install path — quick install, clone and symlink, and plugin marketplace — so users installing any way know what to install for full leverage. ([issues/237](https://github.com/couimet/my-claude-skills/issues/237))

## 2026.08.30

### Added

- New `g2q` skill wraps the grilling method and emits a `/question`-format questions file for a topic or working document, so grilling a plan no longer needs a hand-written prompt. ([issues/236](https://github.com/couimet/my-claude-skills/issues/236))

### Changed

- `/start-issue` and `/tackle-pr-comment` grill their drafted plan or analysis via `/g2q` before creating the working document, and gate plan production on the answers: when the pass raises questions, the note or scratchpad is created only as a pending stub carrying a banner that names the questions file by full path and a `Draft:` line that records where the full unfinalized draft lives, and the finalized plan is written after the answers arrive by folding them into that draft. ([issues/236](https://github.com/couimet/my-claude-skills/issues/236))
- `/question` delegates the challenge of what to ask to `/g2q` on a bare `/question <topic>` call, so every standalone caller gains grilling, and gains a `--format-only` mode that skips the challenge and only creates the file (`/g2q` uses it after grilling, which breaks the otherwise circular `/question` <-> `/g2q` delegation). The trigger predicate moves with the challenge into `/g2q`, which becomes the single source of trigger truth. ([issues/236](https://github.com/couimet/my-claude-skills/issues/236))

## 2026.08.29

### Added

- New `concise-output` foundation skill: prose regions in generated files get a conciseness pass that invokes the external `/asd-ste100` skill (Simplified Technical English) when installed and a condensed built-in fallback when it is not; machine-readable regions are preserved and direct invocation prints only rewritten text; wired into `/prose-style` so all content skills inherit the pass. ([issues/235](https://github.com/couimet/my-claude-skills/issues/235))

### Changed

- Existing skills' instruction prose and descriptions tightened with the STE-flavored conciseness pass. ([issues/235](https://github.com/couimet/my-claude-skills/issues/235))

## 2026.08.27

### Changed

- `/question` trigger guidance moved to the top and rewritten as a testable checklist (step/order/file impact, precedent, user-facing, rework cost) with a worked borderline example and a fallback rule for skipped questions; `/start-issue` now defers to it as the single source of trigger truth with a defined bar. ([issues/229](https://github.com/couimet/my-claude-skills/issues/229))

## 2026.08.26

### Added

- New `/release-article` skill gathers release context (changelog, README, prior articles, promotion registry) and drafts a dev.to article with promotion copy and a cross-repo registration handoff. ([issues/228](https://github.com/couimet/my-claude-skills/issues/228))

## 2026.08.25

### Added

- Skills are now installable through the skills CLI: `npx skills add couimet/my-claude-skills --global` installs the whole suite (or a `--skill` subset) straight from the GitHub repo, joining the clone + `install.sh` and plugin-marketplace paths; the README documents the quick install and updates via `npx skills update`. ([issues/208](https://github.com/couimet/my-claude-skills/issues/208))

### Fixed

- `/rebase-issue` no longer fails on macOS: `apply-stacked-diff.sh` used a BSD-incompatible `mktemp` template, so the patch file collided on every run after the first. ([issues/208](https://github.com/couimet/my-claude-skills/issues/208))

## 2026.08.19.1

### Added

- `/cleanup-issue --sweep` mode: `find-obsolete-issue-dirs.sh` lists `.claude-work/issues/` folders whose PRs merged into main or whose issues closed with no open PR and no local branch, then asks for confirmation before deleting. `/start-issue` Step 0 now offers pruning when 5 or more obsolete folders accumulate. ([issues/219](https://github.com/couimet/my-claude-skills/issues/219))

## 2026.08.19

### Changed

- Composite skills now declare the complete permission set for their nested skill calls, so nested workflows no longer stop for unexpected permission prompts; a repo-local check now validates transitive permission coverage in CI, and /finish-issue flags newly introduced gaps on PRs that change skills. ([issues/217](https://github.com/couimet/my-claude-skills/issues/217))

## 2026.08.18

### Changed

- Converted `/create-github-issue` to write its issue-body draft via `/note` instead of `/scratchpad`, completing the note-default migration. Added the `/note` transitive permissions to the skill's `allowed-tools` and removed the now-unused `/scratchpad` transitive entries. ([issues/216](https://github.com/couimet/my-claude-skills/issues/216))

## 2026.07.31

### Changed

- Internal pointer paths (active-plan, last-finish-issue) are no longer printed in `/start-issue`, `/start-side-quest`, and `/finish-issue` terminal output; these are implementation details consumed by downstream skills, not user-actionable paths. "Files created:" sections simplified to direct labels. ([issues/213](https://github.com/couimet/my-claude-skills/issues/213))

## 2026.07.27

### Added

- Added Claude Code marketplace support via `.claude-plugin/plugin.json` and `.claude-plugin/marketplace.json`, making skills installable through `/plugin marketplace add couimet/my-claude-skills` and `/plugin install my-claude-skills@my-claude-skills` as an alternative to the direct `git clone` + `install.sh` workflow ([issues/207](https://github.com/couimet/my-claude-skills/issues/207))

## 2026.07.22

### Fixed

- `resolve-target.sh`: use `gh pr list` as authoritative source for stacked PR base refs, classify all non-main/master targets as stacked mode (including custom branches like `origin/issues/*`), and error on stale base-branch markers instead of silently falling back to `origin/main` ([issues/205](https://github.com/couimet/my-claude-skills/issues/205))

## 2026.07.19

### Changed

- `/start-issue` now writes a base-branch marker file at `.claude-work/issues/<ID>/base-branch` recording the branch the work was cut from. Always written — even when the base is `origin/main` — so `/rebase-issue` has a single, consistent code path for target resolution. ([issues/202](https://github.com/couimet/my-claude-skills/issues/202))
- `/rebase-issue` now handles stacked PRs (branches built on other `issues/*` branches) by applying only the unique diff instead of replaying every commit via `git rebase`. The base branch is resolved from the marker file written by `/start-issue`; if the recorded base still exists remotely, stacked diff-apply mode captures only the unique changes, preventing old-commit residue from contaminating the squashed diff. If the base is gone (merged/deleted), the branch automatically graduates to `origin/main` normal rebase. Target resolution is extracted into `resolve-target.sh` for deterministic outcomes, and the diff-apply procedure is extracted into `apply-stacked-diff.sh` with per-run unique resource names (`mktemp`, PID-based branch refs), `trap` cleanup on all exit paths, and `git apply --reject` for actionable conflict artifacts. `Bash(git branch *)` restricted to `Bash(git branch --show-current)` — temp branch operations moved into the script. ([issues/202](https://github.com/couimet/my-claude-skills/issues/202))

## 2026.07.14.3

### Added

- `/add-github-dependency` skill: add `blocked-by` or `is-blocking` dependency relationships between GitHub issues using the native `addBlockedBy` mutation. Works cross-repo — node IDs are globally unique, so same-repo and cross-repo linking use the same code path. Accepts a relationship type and target URL as arguments (e.g., `/add-github-dependency blocked-by https://github.com/other/repo/issues/42`). ([issues/182](https://github.com/couimet/my-claude-skills/issues/182))

### Changed

- `/create-github-issue` now infers dependency relationships from natural language in issue drafts — "depends on", "blocked by", "waiting on", "this blocks", "unblocks", etc. — and creates native dependency links via `addBlockedBy` at issue creation time. No required phrasing. Cross-references `/add-github-dependency` for post-creation workflows. Backed by a unified `link-dependency.sh` script shared by both skills. ([issues/182](https://github.com/couimet/my-claude-skills/issues/182))

## 2026.07.14.2

### Added

- `/finish-issue-hook` foundation skill at `.claude/skills/finish-issue-hook/SKILL.md` checks that CHANGELOG.md was modified on user-facing branches and validates heading order before PR creation. ([issues/199](https://github.com/couimet/my-claude-skills/issues/199))

### Fixed

- CHANGELOG version headings were out of descending order across multiple releases. Re-sorted into strict newest-first order, added an ordering rule to CLAUDE.md CHANGELOG Conventions, and hardened `/changelog` to enforce descending placement with CalVer and SemVer examples plus a post-write verification step. ([issues/199](https://github.com/couimet/my-claude-skills/issues/199))

## 2026.07.14.1

### Fixed

- Fixed a one-word plural typo in `/skill-hooks`: the convention line said `{parent-skill}-hooks` (plural) while the rest of the repo consistently uses `-hook` (singular). This was the last remaining inconsistency from the June 17 rename. ([issues/192](https://github.com/couimet/my-claude-skills/issues/192))

## 2026.07.14

### Fixed

- `/start-issue`, `/finish-issue`, `/start-side-quest`, `/tackle-pr-comment`, and `/breadcrumb` now include `Bash(mkdir -p *)` in their `allowed-tools`, eliminating permission prompts that fired whenever `/note` (invoked transitively) or `/breadcrumb` needed to create a `.claude-work/` directory. The transitive coverage rule in CLAUDE.md requires the top-level skill to declare every command its dependencies may call. ([issues/194](https://github.com/couimet/my-claude-skills/issues/194))

## 2026.07.13

### Added

- New `/rebase-issue` skill for rebasing issue branches onto origin/main after upstream PRs merge. Handles fetch, conflict resolution, squash, commit message sourcing, and push confirmation. ([issues/186](https://github.com/couimet/my-claude-skills/issues/186))

### Changed

- `/finish-issue` now writes a `last-finish-issue` pointer file after generating the PR description, so `/rebase-issue` can reliably find the commit message. ([issues/186](https://github.com/couimet/my-claude-skills/issues/186))

## 2026.07.12

### Changed

- Removed `Files:` footer from `/commit-msg` output. The footer listed changed files with line counts from `git diff --stat`, which largely repeated what the diff already shows above the commit message file. The derivation rule, examples, and test fixtures have all been updated to drop it. ([issues/185](https://github.com/couimet/my-claude-skills/issues/185))

## 2026.07.10.1

### Fixed

- Relative path friction in skill terminal output. After the worktree-aware `.claude-work/` changes in [issues/173](https://github.com/couimet/my-claude-skills/issues/173), path-producing scripts correctly emit absolute paths but the SKILL.md prose described paths in relative form (`.claude-work/...`), which the LLM sometimes echoed back — producing paths that aren't CMD+CLICKable, especially in worktree setups where `.claude-work/` is at the main checkout root. All path-reporting instructions now require absolute paths, and `/prose-style`'s absolute-paths rule establishes this as a global convention. ([issues/184](https://github.com/couimet/my-claude-skills/issues/184))

## 2026.07.10

### Added

- Skill attribution footers on commit messages, PR descriptions, and GitHub issue bodies. Each footer names the skill, its version, and links back to this repo. `/commit-msg` uses a `Skill:` git trailer; `/finish-issue` and `/create-github-issue` use a markdown-linked prose line matching the harness convention. ([issues/181](https://github.com/couimet/my-claude-skills/issues/181))

## 2026.07.02

### Added

- Added `.claude/settings.json` with `ask` permission guardrails for `install.sh` and `setup.sh` — Claude will prompt before running either script, since `install.sh` modifies `~/.claude/skills/` (global Claude config) and `setup.sh` installs system packages. Updated `.gitignore` with a negation pattern so the committed settings file is not blocked by the blanket `.claude/` ignore. ([issues/178](https://github.com/couimet/my-claude-skills/issues/178))

### Changed

- Refreshed `CLAUDE.md` with a Repository Layout section documenting `install.sh`, `setup.sh`, `demo/`, `docs/ADR/`, `scripts/stamp-skills.sh`, and the `versions.mk` include. ([issues/178](https://github.com/couimet/my-claude-skills/issues/178))

## 2026.06.25.1

### Changed

- Made `.claude-work/` path resolution git worktree-aware. In a linked git worktree, `.claude-work/` now lives at the main checkout root (shared across all worktrees) instead of the worktree root, preventing duplicate artifacts. Added `claude-work-root.sh` helper that returns the absolute shared path. Updated `target-path.sh`, `note`, `breadcrumb`, and all reading skills (`finish-issue`, `cleanup-issue`, `start-issue`, `start-side-quest`, `tackle-scratchpad-block`, `tackle-pr-comment`, `create-github-issue`) to use it. All `.claude-work/` paths are now absolute to avoid ambiguity. ([issues/173](https://github.com/couimet/my-claude-skills/issues/173))

## 2026.06.25

### Fixed

- Fixed `update-project-status.sh` path in `/start-issue` to use `~/.claude/skills/` instead of `<project-root>/skills/`, so the script is found regardless of whether the target project has vendored skills. ([issues/172](https://github.com/couimet/my-claude-skills/issues/172))

## 2026.06.18.1

### Fixed

- Added `target-path.sh` to `allowed-tools` for all five user-invocable skills (`start-issue`, `finish-issue`, `start-side-quest`, `tackle-pr-comment`, `create-github-issue`) that cross-reference foundation skills which call it. Previously, following a foundation skill's instructions inline (without going through `Skill()`) would run the script against the top-level skill's `allowed-tools` and prompt the user. ([issues/166](https://github.com/couimet/my-claude-skills/issues/166))

## 2026.06.18

### Changed

- `/commit-msg` now always creates a new auto-numbered file (never edits an existing one), uses a hard Gate to exclude already-committed topics from the message body, and appends a `Files:` footer to every file for immediate scope visibility. ([issues/164](https://github.com/couimet/my-claude-skills/issues/164))

## 2026.06.17

### Fixed

- Renamed hook skill convention from plural `{parent}-hooks` to singular `{parent}-hook` (`start-issue-hook`, `finish-issue-hook`, `start-side-quest-hook`). A project defines exactly one hook skill per parent skill, so singular is more accurate. ([issues/155](https://github.com/couimet/my-claude-skills/issues/155))

## 2026.06.16.1

### Changed

- `/start-issue` now detects GitHub Projects V2 membership and moves the issue to "In Progress" on each linked board, with a comment documenting the transition. ([issues/160](https://github.com/couimet/my-claude-skills/issues/160))

## 2026.06.16

### Changed

- `/finish-issue` PR description template now requires capability-focused Changes bullets with a concrete rule and before/after example, replacing the soft "group related changes" guidance. The Key Discoveries section populates from breadcrumbs or the active plan and is omitted entirely when empty. The unused `--scratchpad` opt-in was removed. ([issues/154](https://github.com/couimet/my-claude-skills/issues/154))

## 2026.06.15.1

### Added

- `/commit-msg` and `/finish-issue` now anchor content generation to the final git diff instead of conversation context. When edits are added then reverted in the same working tree, or approaches are tried then replaced, the generated commit message and PR description no longer mention those intermediate states. The diff is the single source of truth for what changed. ([issues/152](https://github.com/couimet/my-claude-skills/issues/152))

## 2026.06.15

### Added

- Skill extension hooks: `/start-issue`, `/finish-issue`, and `/start-side-quest` now include hook points that consult project-local foundation skills (`start-issue-hooks`, `finish-issue-hooks`, `start-side-quest-hooks`) for additional plan steps, verification checks, and PR description sections. Projects opt in by creating these hook skills in their own repository's `.claude/skills/` directory (e.g., a project adds `.claude/skills/start-issue-hooks/SKILL.md` with its project-specific requirements; the global skills in `~/.claude/skills/` remain untouched). No fork needed, zero overhead for projects that don't define hooks. Hooks add requirements only (no behavior replacement), optimizing for frugal token consumption. Documented in `docs/ADR/001-skill-extension-hooks.md`, `skills/skill-hooks/SKILL.md`, and `README.md`. ([issues/155](https://github.com/couimet/my-claude-skills/issues/155))

## 2026.06.07

### Added

- New `/pre-write` foundation skill defines the think-before-writing rule: complete all reasoning before producing any file content. Content-generating skills (`/note`, `/scratchpad`, `/question`, `/commit-msg`, `/finish-issue`, `/start-issue`) now reference it, preventing in-progress deliberation from leaking into generated files. Documented in `README.md` and `skills/README.md`. ([issues/147](https://github.com/couimet/my-claude-skills/issues/147))

## 2026.06.05.1

### Fixed

- `target-path.sh` now anchors all directory operations to the git repo root via `git rev-parse --show-toplevel`, so running a skill from a subdirectory no longer creates a rogue `.claude-work/` tree at the wrong level. Added a bats test covering the subdirectory-CWD scenario ([issues/148](https://github.com/couimet/my-claude-skills/issues/148))

## 2026.06.05

### Fixed

- `/start-issue` now fetches issue comments alongside the body and explicitly instructs the LLM to read every comment before planning. Previously, `gh issue view` omitted `comments` from its JSON fields entirely, so any CodeRabbit analysis or follow-up discussion added after the original description was invisible when the plan was formed ([issues/146](https://github.com/couimet/my-claude-skills/issues/146))

## 2026.05.25

### Changed

- README "See It In Action" section now leads with the current `/note`-based default flow and a refreshed mermaid diagram. The original `/scratchpad`-based walkthrough is preserved verbatim inside a collapsed `<details>` memorabilia block alongside the existing demo. Quick Start was re-ordered to introduce `/note` first, then `/scratchpad`, matching the May 2026 migration. CLAUDE.md's issue workflow description was updated to describe the note default with the scratchpad opt-in. An "Update" blockquote at the top of `demo/real-life/issues-10/TIMELINE.md` now signals that the demo predates the migration and links to the article ([issues/142](https://github.com/couimet/my-claude-skills/issues/142))

### Fixed

- CodeRabbit badge in README header. Stripped the custom styling params that were keeping shields.io stuck on a cached "provider or repo not found" response.
- `make lint` now ignores `.history/**` (IDE backup snapshots), matching the existing `demo/**` ignore.

## 2026.05.21

### Changed

- Second pass of LinkedIn-post prompt-optimization advice across `/start-issue`, `/tackle-pr-comment`, `/finish-issue`, and `/tackle-scratchpad-block`: added Output Anchors blocks to the prose-producing skills, a rules-restate-and-re-read prelude to the executor skills, and a one-line reasoning push at the point each skill writes prose. Also rewrote four remaining negative imperatives to positive form ([issues/138](https://github.com/couimet/my-claude-skills/issues/138))

## 2026.05.15

### Changed

- Skill prose updated across all 20 skills to follow LinkedIn-post prompt-optimization advice: em dashes replaced with standard punctuation, negative instructions rephrased positively where it improves clarity, and text-producing skills now include explicit Length/Format/Tone output anchors. Self-checks in text-producing skills now also skim for common AI-writing patterns like filler phrases and vague conclusions ([issues/136](https://github.com/couimet/my-claude-skills/issues/136))

### Fixed

- `/ensure-gitignore` now always targets the project root `.gitignore` (resolved via `git rev-parse --show-toplevel`) instead of resolving relative to the current working directory, preventing accidental `.gitignore` creation in subdirectories

## 2026.05.01

### Fixed

- `target-path.sh` now accepts `notes` as a valid `--type` value, producing `.claude-work/issues/<ID>/notes/NNNN-<slug>.txt` on issue branches and `.claude-work/notes/NNNN-<slug>.txt` elsewhere. Previously, callers that passed `--type notes` received a `T100` error because `notes` was missing from the allowlist. The `/issue-context` SKILL.md contract signature is updated to match ([issues/134](https://github.com/couimet/my-claude-skills/issues/134))

## 2026.04.27

### Changed

- `/start-issue` now explicitly instructs the LLM to call `/finish-issue` directly after note-based implementation — skipping `/commit-msg`, which is redundant when a single session covers all the work. `/tackle-scratchpad-block`'s note-flow STOP message gains the same "When done, call `/finish-issue` directly" reminder ([issues/132](https://github.com/couimet/my-claude-skills/issues/132))

## 2026.04.24

### Changed

- `/start-issue`, `/start-side-quest`, `/tackle-pr-comment`, and `/finish-issue` now default to creating a `/note` instead of a `/scratchpad` for their working documents; the premise is that LLMs are strong enough at self-organizing tasks in-session that the structured scratchpad + `/tackle-scratchpad-block` chain is best reserved for cases where the user wants formal step tracking. Users opt into the scratchpad path via `--scratchpad` on the skill invocation or equivalent natural-language triggers ("use a scratchpad", "with step tracking", "formal plan") ([issues/126](https://github.com/couimet/my-claude-skills/issues/126))
- `/start-issue` and `/start-side-quest` now write an `active-plan` pointer (`.claude-work/issues/<ID>/active-plan` or `.claude-work/active-plan-<slug>`) naming the working document they created — `/finish-issue` reads the pointer to resolve the primary plan without globbing. `/tackle-scratchpad-block` also reads the pointer and prints a specific note-vs-scratchpad guidance message when invoked against a note ([issues/126](https://github.com/couimet/my-claude-skills/issues/126))
- Removed redundant sections across multiple skills; the main objective is to decrease token consumption when generating content and when reading those files again.
  Ex: `## Files to Modify` (already carried inline by Plan steps), `## Documentation & Discoverability` (`/finish-issue` owns this at wrap-up time), `## Acceptance Criteria` (Claude reads these from the live issue fetch), `## Reviewer Feedback Summary` and `## Recommendations` (both duplicated the per-item Analysis), `## Why Split This Out` and side-quest `## Acceptance Criteria` (invariant bullets with no per-quest signal), and the `## Documentation` PR description section (folded into `## Changes` as a trailing note). The `## Assumptions Made` section is now omit-if-none; `Reason:` lines in PR-comment analysis are omit-if-self-evident; `Type/Priority/Scope:` and `Origin:` metadata fields dropped as zero-signal noise ([issues/126](https://github.com/couimet/my-claude-skills/issues/126))

## 2026.04.22

### Fixed

- `/scratchpad`, `/question`, `/commit-msg`, and `/create-github-issue` now invoke their foundation scripts via absolute `~/.claude/skills/...` paths instead of relative `skills/...` paths — the relative form only resolved when Claude was running from inside the `my-claude-skills` repo, so these skills broke with `Exit 127: no such file or directory` in every other project. Contract docs (`/issue-context`, `/ensure-gitignore`, `/auto-number`, `/file-placement`) updated to the same pattern for consistency

## 2026.04.20.1

### Added

- New `/prose-style` foundation skill consolidating the hard-wrap rule, code-reference format, and GitHub-reference format — previously repeated as three-line epilogues in ~11 skills and split across separate `/code-ref` and `/github-ref` foundations ([issues/120](https://github.com/couimet/my-claude-skills/issues/120))
- New `skills/issue-context/target-path.sh` shell script — resolves the full `.claude-work/` file path from the current branch in one call, combining branch detection, issue-ID extraction, slug normalization, and auto-numbering ([issues/120](https://github.com/couimet/my-claude-skills/issues/120))

### Changed

- `/scratchpad`, `/question`, and `/commit-msg` now call `target-path.sh` instead of inlining ~35 lines of branch-parsing and auto-numbering Markdown per skill; the deterministic logic moves to a shell script that returns one line of stdout and burns zero reasoning tokens ([issues/120](https://github.com/couimet/my-claude-skills/issues/120))
- Skill descriptions for `/scratchpad` and `/tackle-scratchpad-block` compressed; step-JSON schema examples stripped from `/start-issue`, `/start-side-quest`, and `/tackle-pr-comment` in favor of a single reference to `/scratchpad`'s Step Tracking section ([issues/120](https://github.com/couimet/my-claude-skills/issues/120))

### Removed

- `/code-ref` and `/github-ref` skills — their content lives in `/prose-style` ([issues/120](https://github.com/couimet/my-claude-skills/issues/120))
- `/issue-context` Markdown body reduced to a thin script contract — the 118-line foundation no longer auto-consults on every file-creation task ([issues/120](https://github.com/couimet/my-claude-skills/issues/120))
- `/audit-efficiency` skill — the independent audit that motivated this refactor showed the in-repo skill's HIGH/MEDIUM/LOW framing was itself a source of bias; the replacement is [docs/run-an-audit.md](https://github.com/couimet/my-claude-skills/blob/main/docs/run-an-audit.md), a prompt to paste into a fresh Claude Code session ([issues/120](https://github.com/couimet/my-claude-skills/issues/120))

## 2026.04.20

### Fixed

- `/question`, `/scratchpad`, and `/commit-msg` now reliably produce unique `NNNN-` prefixes when used outside an `issues/*` branch; the skills inline branch detection and the `auto-number.sh` call instead of delegating to `/issue-context`, closing a gap where the delegation chain was sometimes shortcut and every flat-root file ended up with the same `0001-` prefix ([issues/119](https://github.com/couimet/my-claude-skills/issues/119))

## 2026.03.29

### Added

- New `/note` skill — lightweight alternative to `/scratchpad` for capturing findings, results, and analysis with zero foundation skill dependencies; uses timestamp-based filenames and inlines branch detection for issue-scoped organization without token overhead ([issues/117](https://github.com/couimet/my-claude-skills/issues/117))

## 2026.03.25

### Changed

- `/tackle-scratchpad-block` and `/finish-issue` descriptions refined for better trigger precision — Claude now has clearer context about when to invoke each skill ([issues/115](https://github.com/couimet/my-claude-skills/issues/115))
- `/start-issue` now runs issue fetch and self-assign as parallel tool calls, saving a round-trip on every invocation ([issues/115](https://github.com/couimet/my-claude-skills/issues/115))

## 2026.03.19

### Added

- New `/changelog` skill — creates CHANGELOG entries with user-facing tone guardrails, thematic grouping (places entries near related content instead of appending), and a soft-warning blocklist for implementation-detail leaks; adapts to SemVer, CalVer, and mono-repo layouts ([issues/112](https://github.com/couimet/my-claude-skills/issues/112))

## 2026.03.18.1

### Changed

- `/commit-msg` now scales verbosity to change complexity — trivial commits (docs, version bumps) produce a subject line only, moderate commits get a short body, substantial commits get the full template with Benefits ([issues/110](https://github.com/couimet/my-claude-skills/issues/110))
- Commit messages no longer include the current working issue link — `/finish-issue` owns issue linkage in the PR description ([issues/110](https://github.com/couimet/my-claude-skills/issues/110))

## 2026.03.18

### Changed

- `/start-issue` now automatically assigns the issue to the current user via `gh issue edit --add-assignee @me` — additive (preserves existing assignees) and idempotent ([issues/96](https://github.com/couimet/my-claude-skills/issues/96))

## 2026.03.16.3

### Changed

- Added test-failure recovery guidance to `/tackle-scratchpad-block` — clarifies that on failure the step stays `in_progress`, no commit message is created, and the user should fix and re-invoke ([issues/88](https://github.com/couimet/my-claude-skills/issues/88))

## 2026.03.16.2

### Changed

- Extracted label discovery strategy from `/create-github-issue` into a new `/label-discovery` foundation skill — saves ~200 tokens per issue creation and enables reuse ([issues/87](https://github.com/couimet/my-claude-skills/issues/87))

## 2026.03.16.1

### Changed

- Added multi-candidate step selection note to `/start-issue` output — users now see how to specify a step ID (`#S002`) when multiple steps have no dependencies ([issues/86](https://github.com/couimet/my-claude-skills/issues/86))

## 2026.03.16

### Changed

- Added `--mkdir` flag to `auto-number.sh` so foundation skills no longer need a separate `mkdir -p` Bash call to create `.claude-work/` subdirectories — eliminates the annoying permission prompt on first use ([issues/103](https://github.com/couimet/my-claude-skills/issues/103))

## 2026.03.15.1

### Changed

- Deduplicated the ephemeral path rule ("never reference `.claude-work/` paths in output") into `/file-placement` foundation skill — removed duplicate definitions from `/commit-msg`, `/finish-issue`, and `/tackle-scratchpad-block` ([issues/85](https://github.com/couimet/my-claude-skills/issues/85))

## 2026.03.15

### Changed

- Consolidated `/finish-issue` PR description templates — replaced two nearly identical issue-mode and side-quest-mode templates with a single unified template using conditional notes in the Related section, saving ~40 lines per invocation ([issues/83](https://github.com/couimet/my-claude-skills/issues/83))

## 2026.03.14.1

### Changed

- Moved design rationale from `/auto-number` and `/ensure-gitignore` SKILL.md files into `skills/README.md` Architecture section — removes ~22 lines from per-invocation context while keeping the rationale discoverable ([issues/84](https://github.com/couimet/my-claude-skills/issues/84))

## 2026.03.14

### Added

- New `/scratchpad-ref-format` foundation skill — defines the 4 invocation forms for referencing scratchpad steps (`#S`, `#L`, space-separated, bare-path auto-select) in one place ([issues/82](https://github.com/couimet/my-claude-skills/issues/82))

### Changed

- `/tackle-scratchpad-block`: replaced 17 lines of inline invocation-form parsing with a single cross-reference to `/scratchpad-ref-format`, reducing token overhead on the most-invoked composite skill ([issues/82](https://github.com/couimet/my-claude-skills/issues/82))

## 2026.03.13.2

### Fixed

- Propagated `allowed-tools` patterns for `auto-number.sh` and `ensure-gitignore.sh` to all skills that trigger them — foundation skills (`/scratchpad`, `/commit-msg`, `/question`, `/breadcrumb`) and top-level skills (`/start-issue`, `/finish-issue`, `/start-side-quest`, `/tackle-pr-comment`, `/create-github-issue`) — eliminating permission prompts during workflow execution ([issues/79](https://github.com/couimet/my-claude-skills/issues/79))
- `auto-number.sh` now tolerates `prefix` and `suffix` as positional arguments (treated as `--mode` value) instead of erroring with E002, preventing failures from LLM-generated invocations ([issues/79](https://github.com/couimet/my-claude-skills/issues/79))

## 2026.03.13.1

### Fixed

- `/tackle-pr-comment`: `allowed-tools` patterns for listing PR and issue comments were missing trailing wildcards, causing approval prompts when `--jq` flags were appended ([issues/77](https://github.com/couimet/my-claude-skills/issues/77))

## 2026.03.13

### Changed

- `/create-github-issue`: sub-issue linking moved to `link-sub-issue.sh` script, eliminating permission prompts from compound bash commands that didn't match `allowed-tools` globs ([issues/76](https://github.com/couimet/my-claude-skills/issues/76))
- `/create-github-issue`: issue body written to scratchpads folder via Write tool instead of heredoc, keeping the body traceable and avoiding compound command permission prompts ([issues/76](https://github.com/couimet/my-claude-skills/issues/76))

### Added

- `/create-github-issue`: optional `**Target repo:** owner/repo` line in file drafts to create issues in a different repository ([issues/76](https://github.com/couimet/my-claude-skills/issues/76))

## 2026.03.12.1

### Changed

- `/finish-issue`: PR descriptions now use the repo's `pull_request_template.md` when present, falling back to the built-in template when none is found ([issues/74](https://github.com/couimet/my-claude-skills/issues/74))

## 2026.03.12

### Changed

- `/tackle-scratchpad-block`: done steps are now collapsed in working context (id/title/status only), discarding tasks/files/done_when/depends_on that carry no actionable information once a step is complete — reduces token usage on multi-step plans ([issues/71](https://github.com/couimet/my-claude-skills/issues/71))

## 2026.03.11

### Changed

- `/code-ref` and `/github-ref` conventions are now inlined directly into each referencing skill instead of being loaded as separate foundation skills on every invocation, eliminating repeated context-window overhead across sessions ([issues/70](https://github.com/couimet/my-claude-skills/issues/70))
- "## Prose Style" section renamed to "## Output Format" in breadcrumb, cleanup-issue, question, and scratchpad skills — the section now covers code ref and GitHub ref formatting in addition to prose wrapping ([issues/70](https://github.com/couimet/my-claude-skills/issues/70))

## 2026.03.05.3

### Changed

- `/tackle-scratchpad-block` — final step of multi-step scratchpads now creates a `/commit-msg` file before invoking `/finish-issue`; single-step scratchpads with `finish_issue_on_complete: true` skip `/commit-msg` and go straight to `/finish-issue` (scratchpads without that qualifier always create a `/commit-msg` file, regardless of step count) ([issues/68](https://github.com/couimet/my-claude-skills/issues/68))

## 2026.03.05.2

### Changed

- `/create-github-issue` Step 7: added prose note explaining that the `jq -n --input` pattern is used to avoid zsh history-expansion stripping `!` from GraphQL type annotations (`String!`, `Int!`, `ID!`) inside `$()` command substitutions ([issues/63](https://github.com/couimet/my-claude-skills/issues/63))

## 2026.03.05

### Changed

- `auto-number`: improved E002 error message when `prefix` or `suffix` is passed as a positional argument; message now includes a did-you-mean hint (`--mode prefix`/`--mode suffix`) and notes that prefix is the default so `--mode` can be omitted entirely ([issues/64](https://github.com/couimet/my-claude-skills/issues/64))
- `auto-number` SKILL.md: added "Common Mistakes" section with WRONG vs RIGHT examples to prevent Claude from passing `prefix`/`suffix` positionally; added explicit note that prefix is the default and `--mode` should be omitted for prefix mode ([issues/64](https://github.com/couimet/my-claude-skills/issues/64))

## 2026.03.04

### Changed

- `/tackle-scratchpad-block` — replaces the single-step shortcut (step-count proxy) with an explicit `"finish_issue_on_complete"` metadata check: `/finish-issue` is now invoked only when all steps are `"done"` AND the top-level `"finish_issue_on_complete": true` field is present in the JSON block; absent or `false` always produces a `/commit-msg` file regardless of step count, preventing premature `/finish-issue` invocations from CI fix scratchpads and `/tackle-pr-comment` scratchpads ([issues/62](https://github.com/couimet/my-claude-skills/issues/62))
- `/start-issue` — adds `"finish_issue_on_complete": true` to the generated JSON block in the implementation plan template, opting the primary issue deliverable into the automatic `/finish-issue` flow ([issues/62](https://github.com/couimet/my-claude-skills/issues/62))
- `/start-side-quest` — replaces the freeform `## Changes` numbered list with a JSON steps block carrying `"finish_issue_on_complete": true`, making side-quest scratchpads consistent with `/start-issue` and enabling `/tackle-scratchpad-block` step tracking ([issues/62](https://github.com/couimet/my-claude-skills/issues/62))
- `/scratchpad` — documents `"finish_issue_on_complete"` in the JSON schema example (default `false`) and Field Reference, with a new "Top-level fields" / "Step-level fields" split for clarity ([issues/62](https://github.com/couimet/my-claude-skills/issues/62))

## 2026.03.03

### Fixed

- `/create-github-issue` — Step 7 sub-issue linking no longer fails in zsh due to `!` being stripped from GraphQL type annotations (`String!`, `Int!`, `ID!`) by history expansion inside `$()` command substitutions; the node-ID query is now written to `/tmp/gql-nodes.json` via a `<<'GRAPHQL'` heredoc and read with `--input`, and the mutation file is built with `jq -n --arg` and read with `--input` ([issues/56](https://github.com/couimet/my-claude-skills/issues/56))

## 2026.03.02.1

### Changed

- `/tackle-scratchpad-block` — single-step shortcut: when the scratchpad JSON block contains exactly one step, `/finish-issue` is invoked directly after the step completes instead of creating a `/commit-msg` file; multi-step behavior is unchanged ([issues/57](https://github.com/couimet/my-claude-skills/issues/57))

## 2026.03.02

### Added

- `ensure-gitignore` skill — shell script that checks/appends the `.claude-work/` sentinel to `.gitignore` in one Bash call; replaces the previous read-check-append instructions in `/issue-context` that loaded file contents into Claude's context on every foundation skill invocation ([issues/43](https://github.com/couimet/my-claude-skills/issues/43))
- `audit-efficiency` skill — user-invocable; scans any project's `skills/` directory for token-consumption inefficiencies: shell-script candidates (read-check-append patterns, pure computation, existence checks), step sequence parallelization opportunities, and cross-reference loading overhead; outputs a structured HIGH/MEDIUM/LOW impact report ([issues/43](https://github.com/couimet/my-claude-skills/issues/43))

### Changed

- `/issue-context` — `## Ensure .gitignore` section now delegates to `skills/ensure-gitignore/ensure-gitignore.sh` instead of instructing Claude to read the file manually; consistent with the script-backed skill pattern established by `/auto-number` ([issues/43](https://github.com/couimet/my-claude-skills/issues/43))

## 2026.03.01.1

### Added

- `CLAUDE.md` — project-level guidance for AI agents covering development commands, skills architecture (SKILL.md front matter, invocable vs foundation skills, `/skill-name` cross-reference syntax), the issue workflow chain, working files policy, CHANGELOG conventions, and prose formatting rules ([issues/42](https://github.com/couimet/my-claude-skills/issues/42))

## 2026.03.01

### Changed

- All prose-generating skills — removed the `/prose-style` sub-skill reference pattern; each skill now embeds the no-wrap rule directly as an explicit inline instruction ("Never hard-wrap prose output — each paragraph is one continuous line; line breaks for structure only."); the `breadcrumb` skill's generated `.md` file additionally starts with `<!-- markdownlint-disable MD013 -->` to signal intent to markdown-aware tools ([issues/51](https://github.com/couimet/my-claude-skills/issues/51))

### Removed

- `prose-style` skill — deleted; its rules are now embedded directly in each skill that generates prose content rather than maintained as a separately referenced skill

## 2026.02.28

### Fixed

- `/create-github-issue` — Step 7 sub-issue linking no longer requires manual transcription of opaque base64 node IDs; a single shell script now captures IDs into variables via `jq` and passes them programmatically to the mutation, eliminating the copy-paste error mode that caused `NOT_FOUND` failures ([issues/52](https://github.com/couimet/my-claude-skills/issues/52))

## 2026.02.27

### Changed

- `/finish-issue` — extended to support `side-quest/*` branches in addition to `issues/*`; detects branch mode in Step 1, reads breadcrumbs from `.claude-work/breadcrumb-<slug>.md` in side-quest mode, writes PR description to flat `.claude-work/scratchpads/` in side-quest mode; `start-side-quest` Step 5 now references `/finish-issue` for wrap-up ([issues/39](https://github.com/couimet/my-claude-skills/issues/39))

## 2026.02.26.5

### Changed

- `/scratchpad` — `done_when` field description updated from "Optional" to "Recommended for implementation plans"; clarifies when to omit and explicitly notes its role in helping `/tackle-scratchpad-block` confirm step completion ([issues/38](https://github.com/couimet/my-claude-skills/issues/38))

## 2026.02.26.4

### Added

- `/start-issue` — Step 6 report now includes a "Next" line pointing to `/tackle-scratchpad-block` with a bare-path example (auto-selects first pending, unblocked step), bridging the gap between planning and execution ([issues/37](https://github.com/couimet/my-claude-skills/issues/37))

## 2026.02.26.3

### Added

- `/finish-issue` — added scratchpad step-status check as the first item in Pre-PR Verification; warns on pending or in-progress steps and asks for confirmation before proceeding to format, tests, and PR description generation ([issues/36](https://github.com/couimet/my-claude-skills/issues/36))

## 2026.02.26.2

### Added

- `/tackle-scratchpad-block` — added step-ID targeting forms (`#S00N` and space-separated) and bare-path targeting for pending/unblocked steps (auto-select when unique, otherwise list candidates); line-range form (`#L`) unchanged ([issues/33](https://github.com/couimet/my-claude-skills/issues/33))

## 2026.02.26

### Added

- `README` See It In Action — added `/create-github-issue` to the Mermaid lifecycle diagram and as new section 6, explaining when to use it for filing follow-up issues discovered during implementation ([issues/19](https://github.com/couimet/my-claude-skills/issues/19))

## 2026.02.25.3

### Added

- `scripts/stamp-skills.sh` — stamps a `version: CALVER@SHA` field into every `skills/*/SKILL.md` frontmatter; supports `--dry-run`, rich per-file output (`old → new`, `(no change)`, `(new)`), and warn-and-skip for malformed frontmatter ([issues/26](https://github.com/couimet/my-claude-skills/issues/26))
- `.github/workflows/stamp-skills.yml` — CI workflow that runs the stamp script on every push to main and commits back with `[skip ci]`; no-op if all skills already carry the target version ([issues/26](https://github.com/couimet/my-claude-skills/issues/26))
- `Makefile` — `make stamp` target for local invocation with the same CalVer@SHA derivation used by CI ([issues/26](https://github.com/couimet/my-claude-skills/issues/26))

## 2026.02.25.2

### Added

- `.github/workflows/markdownlint.yml` — standalone CI workflow that gates PRs on Markdown formatting ([issues/30](https://github.com/couimet/my-claude-skills/issues/30))
- `setup.sh` — installs `markdownlint-cli2` via Homebrew for local validation ([issues/30](https://github.com/couimet/my-claude-skills/issues/30))
- `Makefile` — `make lint` and `make test` targets as canonical local entry points ([issues/30](https://github.com/couimet/my-claude-skills/issues/30))
- `README` Contributing section — documents the `./setup.sh` + `make lint` + `make test` local workflow ([issues/30](https://github.com/couimet/my-claude-skills/issues/30))

## 2026.02.25

### Added

- `/github-ref` shared rule skill — all 9 output-generating skills now require full GitHub URLs for issue and PR references; never short-form `#NNN` or `PR #NNN` ([issues/25](https://github.com/couimet/my-claude-skills/issues/25))

## 2026.02.24

### Added

- CHANGELOG.md with CalVer versioning scheme and Keep a Changelog structure (#14)
- CI check that warns (non-blocking) when a PR doesn't update CHANGELOG.md (#14)
- Versioning section in README linking to this changelog (#14)
