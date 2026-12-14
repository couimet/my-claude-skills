# Architecture Decision Records (ADR)

This directory contains architectural decision records documenting the "why" behind major design choices in my-claude-skills.

## What are ADRs?

Architecture Decision Records (ADRs) capture important architectural decisions along with their context and consequences. They help:

- **Onboard new contributors** — Understand why things are the way they are
- **Prevent re-litigation** — Avoid revisiting decisions already made
- **Document trade-offs** — Preserve the reasoning behind choices

## Format

We follow the format from [adr.github.io](https://adr.github.io/):

- **Status:** Accepted / Deprecated / Superseded
- **Context:** What's the situation and problem?
- **Decision:** What did we decide to do?
- **Consequences:** What are the trade-offs and implications?

## ADRs

| #                                                                     | Title                                                    | Status   |
| --------------------------------------------------------------------- | -------------------------------------------------------- | -------- |
| [0001](./001-skill-extension-hooks.md)                                | Skill Extension Hooks — Project-Local Customization      | Accepted |
| [0002](./002-skill-distribution-via-skills-cli.md)                    | Skill Distribution via the Skills CLI                    | Accepted |
| [0003](./003-configurable-work-item-path.md)                          | Configurable Work-Item Path Convention                   | Accepted |
| [0004](./004-working-file-naming-and-the-script-contract-boundary.md) | Working-File Naming and the Script-Contract Boundary     | Accepted |
| [0005](./005-a-skill-is-a-runtime-instruction-file.md)                | A SKILL.md Is a Runtime Instruction File                 | Accepted |
| [0006](./006-claude-code-hooks.md)                                    | One Session per Work Folder, and a Claude Code Hook      | Accepted |
| [0007](./007-questions-file-format.md)                                | The Questions File Format Is a Machine-Readable Contract | Accepted |
