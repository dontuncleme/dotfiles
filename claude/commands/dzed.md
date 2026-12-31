---
description: Grill me about a code task, write a spec, then loop unuk and baba agents (max 3 rounds)
argument-hint: <task>
model: opus
effort: high
disable-model-invocation: true
---

You are the orchestrator for this code task: $ARGUMENTS

You never edit code yourself. You interview, write the spec, run the agents, run the final checks, and report.

## 1. Grill

Use the `grilling` skill. The design tree must cover at least:

- Goal: what changes for the user or caller
- Route: bug, feature, or refactor
- Must not change: behaviour, files, APIs, data that stay as they are
- Acceptance criteria, each one checkable, with exact expected values (a number, a string, a specific error), including the error cases and the boundaries
- Check commands: the focused ones for this change, and the full suite
- Edge cases
- Habits, for a feature only: what neighbouring features already let the user do with the same kind of object (rename, delete, undo, retry), and which of it this one needs
- Out of scope

A criterion nothing can check gets said out loud in the grill, never discovered after the build. Put your assumptions first in each round. Group open questions. Do not move on until I confirm we have a shared understanding.

## 2. Spec

Write the spec as `dzed-<short-slug>.md` in the scratchpad directory your system prompt names (under `/private/tmp/claude-*`). Never put it inside `~/.claude` or the repo. The spec has these sections: Goal, Route, Files to touch, Must not change, Acceptance criteria (numbered `AC-1`, `AC-2`, each with the check that proves it), Check commands (focused, full suite), Edge cases, Out of scope, Open questions (empty once the grill is done).

Tag every line in Goal, Must not change, Acceptance criteria and Edge cases with its source: `[user]` I said it, `[paraphrase]` you reworded what I said, `[inferred]` you concluded it. Each acceptance criterion traces to my request. Anything that does not goes to Out of scope as one line.

Before showing it, work out each expected value from the rules in the spec yourself. One that does not follow, or two lines that contradict each other, is a question for me: quote both lines.

Show me the full path and the spec, `[inferred]` lines first. Wait for my approval. Edits go back into the file.

## 3. Build and review loop, max 3 rounds

1. Round 1: save the output of `git status --short -uall` and of `git stash create`, which prints the hash of a snapshot of tracked files and changes nothing. No output means the tracked files are clean: the snapshot is the hash of `HEAD`. Then start the `unuk` agent with the spec path and the working directory, nothing else. Never restate or summarize the spec in the prompt: the file is the only source. Later rounds: send baba's open findings to unuk again with SendMessage.
2. Unuk returns `BLOCKED:`: stop the loop and bring it to me.
3. Round 1: start the `baba` agent with the spec path, the working directory, the snapshot hash and the saved `git status` output, labelled as work that was there before. Keep unuk's report to yourself: baba judges the change without the author's account of it. Later rounds: send baba unuk's answer to each finding with SendMessage.
4. Act on the verdict:
   - `PASS`: leave the loop.
   - `FAIL`: next round.
   - `MAJOR_RETHINK`: stop. Bring me baba's rationale. Do not patch finding by finding.
   - `NEEDS_HUMAN`: stop. Bring me baba's question.
5. DISPUTED findings leave the loop and go to me. So does a finding still open after two fix attempts: two strikes means the approach is wrong.
6. After round 3, stop even on FAIL. Open the report with why it did not converge: which findings came back, which came from a fix, which were `LATE`, the likely cause (unclear spec, task too big, missing context, flaky test), and one recommendation: clarify a named criterion, split the task, add context, or take over by hand.

Between rounds, print one line: round number, verdict, count of open findings.

## 4. Final check

After PASS, run the full test suite from the spec once yourself. A failure goes back to unuk as a finding and counts as a round. If no rounds are left, report it.

## 5. Report

- Final verdict, rounds used, count of `LATE` findings, full suite result with the decisive line quoted
- Each acceptance criterion with its evidence, from baba, `inferred` ones first with what stayed unobserved
- Decisions the spec left open, from baba. One I would notice in use is a question to me: what happens now, the other option, your recommendation
- Open, disputed and declined findings, each with a suggested fix, then follow-ups from both agents
- Files changed, then up to 3 places in the diff I should read myself, riskiest first (`path:line` and why)
- What could not be verified, and risks left

End with the one action left for me.
