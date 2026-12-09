# Finalizing a pending stub

A composite skill that gated its working document on a grill left a pending stub behind: a banner, an outline, and no finalized content. This is the procedure that closes it, and it is the same for every caller. A caller names only what differs: what the document is, which of its sections the answers resolve, and what happens to its pointer.

1. **Check the extractor's output before anything else.** `UNANSWERED:` means stop, name those questions, and wait. `HELD:` above zero means the run is paused: resume grilling by re-running `/g2q` using the stub's outline plus every answer collected so far, and name the newest wave file of the grill. Report the new wave file path, and wait for the user to answer it. The stub stays pending through the pause.
2. **Only when the newest wave file holds nothing** do you fold every answer from every wave into the document and rewrite the stub into the finalized version, resolving each ambiguity per its answer.
3. **Remove the pending-stub banner line.**
4. **Rewrite the same file**, so any pointer that already targets it stays valid.
5. **Report the finalized path and STOP**, matching the caller's no-questions-raised output.

The document is drafted once and finalized once, at the end of the wave sequence. No step before this one writes the finalized version when the gate raised questions.
