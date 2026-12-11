# ADR 007: The Questions File Format Is a Machine-Readable Contract

- **Status:** Accepted
- **Date:** 2026-12-02
- **Issue:** <https://github.com/couimet/my-claude-skills/issues/297>

## Context

`/question-format` is a foundation skill, so its body enters context whenever any skill writes or reads a questions file. That makes it a hot path: `/g2q` writes the files, `/answers-ready` reads them, and two shell scripts parse them. The skill carried the rule and the argument for each rule in the same paragraph, so every invocation paid for reasoning its reader does not need.

ADR 005 says a SKILL.md tells the model what to do now and the argument lives in an ADR. This ADR takes the four arguments out of the skill and leaves the rules behind.

## Decision

The questions-file format is a contract between writers, readers, and two parsers. Four parts of it are not stylistic choices, and each one exists because the alternative failed.

### The closer is mandatory

Every answer ends with `</ANNN>` at column zero. A closer required only for long answers is the dangerous form: the user writes three paragraphs, does not know a closer was needed, and the reader takes the first line and drops the rest without complaint. A mandatory closer makes the failure impossible to reach, and the column-zero rule keeps an answer that quotes a closer from ending the region early.

### The acknowledgment gate is hard

`[RECOMMENDED]` marks an answer that Claude filled in and the user did not review. A standing marker never means acceptance. A consumer that folds answers while a marker stands implements a decision nobody read, so the gate refuses and names the question. Cleared markers are the completion signal, which is why the format carries no separate ready-state field that could disagree with them.

### Waves are separate files

A `/g2q` pass emits its questions in waves, and each wave is its own file. Prior waves are never edited, so the newest file is always the state and a resume has nothing to reconcile. A `Held:` section keeps undrafted questions in the record, and a `Retired:` section explains a question the last answers made moot. A terminal wave carries only `Retired:`.

### Waves carry the grill identity

The first line of every wave is `<!-- grill: <identity> -->`, and the identity is the name of the grill's first wave, without its directory and extension. The sequence key that groups waves strips the timestamp, so two grills of one topic in one directory share it, and a working document gated on one grill could bind to the answers of the other. One machine line gives each grill an identity that every wave keeps, and the sequence rule stays the fallback for a file written before the line existed. The value stays opaque to every reader, so ADR 004 keeps its single owner of the naming scheme.

### The paste-back block names a skill

Every non-terminal file ends with `/answers-ready <absolute path>`, placed after the last closer and before any `Held:` section. It names the skill rather than a shell command because a file that carries an executable command trains a reader to run command strings that arrive through a file.

## Consequences

### Positive

- The skill states the rules, and the argument has one reviewed home.
- A change to the format has a place to record why it changed.

### Negative

- A reader who wants the reasoning must open a second file, which an agent rarely does.

## Alternatives Considered

### Keep the rationale in the skill (rejected)

The argument would sit beside the rule it explains. Rejected because `/question-format` is a foundation skill on a hot path, and ADR 005 puts rationale in the ADR.

### Define the format in a script (rejected)

A parser could own the format. Rejected because the writers are models following prose, not programs, and the extraction script reads a shape it did not create.
