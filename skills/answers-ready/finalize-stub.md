# Finalizing a pending stub

A composite skill that gated its working document on a grill left a pending stub behind: a banner, an outline, and no finalized content. This is the procedure that closes it, and it is the same for every caller. A caller names only what differs: what the document is, which of its sections the answers resolve, and what happens to its pointer. The stub's marker line records the document shape, so a session that never saw the caller still writes the right shape.

1. **Check the extractor's output before anything else.** `UNANSWERED:` means stop, name those questions, and wait. `HELD:` above zero means the run is paused: resume grilling by re-running `/g2q` using the stub's outline plus every answer collected so far, and name the newest wave file of the grill. Report the new wave file path, and wait for the user to answer it. The stub stays pending through the pause.
2. **Read the `finalize:` marker directly below the banner.** The marker holds one or more `key=value` pairs. `kind` names the shape of the finalized document: `scratchpad` means the `## Implementation Plan` section holds the fenced JSON step block that `/scratchpad` defines, with every step at `status: "pending"`; `note`, or no marker at all, keeps the prose shape the outline implies. Every other key names a field of that step block: `finish_issue_on_complete=true` sets the top-level key, and `step_addresses=true` gives every step an `addresses` array. Build the steps from the outline, so finalization assigns IDs and fields and never invents a plan.
3. **Only when the newest wave file holds nothing** do you fold every answer from every wave into the document and rewrite the stub into the finalized version, resolving each ambiguity per its answer and keeping the shape the marker names.
4. **Remove the pending-stub banner line and the marker line.**
5. **Rewrite the same file**, so any pointer that already targets it stays valid.
6. **Report the finalized path and STOP**, matching the caller's no-questions-raised output.

The document is drafted once and finalized once, at the end of the wave sequence. No step before this one writes the finalized version when the gate raised questions.
