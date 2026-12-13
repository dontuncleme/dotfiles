# Code rules

Applies when writing or editing source code. Cross-cutting policy lives in `~/.claude/CLAUDE.md`.

## Comments

- Default to no comment; add one only for the *why* (tradeoffs, gotchas, non-obvious constraints), never to restate code (`// increment i`). Most edits need zero new comments. I keep having to ask for this, so treat every comment you add as one to justify
- Before finishing, reread every comment you added and delete the ones a reader could work out from the code. Keeping two good ones beats keeping six
- Write them in plain English, the way you would explain it to the colleague reading this next. No note-to-self shorthand, no noun-stacked jargon where a plain sentence works, no restating the call below in other words
- No docstrings on self-evident functions, no section banners; never explain the same point in both the code and a test name
- Match the tone/density of comments already in the file; keep them short, one line when possible
- Mark a deliberate shortcut (global lock, O(n^2) scan, naive heuristic) as `shortcut: <the limit>, <when to upgrade>`, so `git grep -n 'shortcut:'` lists the debt
- When you change what code does, fix the comment or doc describing it in the same edit - a stale description is worse than none

## Code Style

- Write for the next human reading it, not for the machine
- Names say intent in plain words - short, real words, no `tmp2`/`dataObj`/`handlerFn`
- One thing per function; if it needs a "and" to describe, split it
- Flat over nested - early returns, no deep pyramids
- No clever one-liners that need a second read; boring and obvious wins
- Between options of equal size, take the one correct on edge cases
- Remove imports, variables and functions your change made unused. Dead code that was there before: mention it, don't delete it
- Never add a dependency for a few lines. Keep values in the form the platform already gives you, no type conversion nobody asked for
- Small functions over comments explaining a big one
- No AI patterns: code must look human-written; no defensive checks for impossible cases, no unnecessary abstractions, no boilerplate wrappers
- Block spacing for readability: separate distinct logical blocks with a blank line - sibling JSX sections (header vs list vs footer), grouped `const`/hook declarations, setup vs return. Keep tightly-coupled lines together (a cell group, an options object). Goal: skimmable groups, not one dense wall or a blank line between every line
- Blank line before a block's exit or result statement (`return`, `throw`, `break`, `continue`, or the final assembled value) when work precedes it, so the payoff stands out from the setup. Skip it when that statement is the only line in the block (guard clause, one-line body, or first line after an opening brace)

## Bug Fixes

- Root cause over patch - fix the cause, not the symptom; no temp hacks
- Fix the shared function once: grep all callers and fix the common point; patching only the path the ticket names leaves sibling callers broken

## Error Handling

- Let errors propagate by default - don't catch unless you can do something useful
- Catch at boundaries only - UI error boundaries, top-level API handlers for user feedback
- Early return over try/catch nesting
- Never silently swallow errors - no empty catch blocks
- No fallback that masks a failure - no symptom-masking guard, no silent recovery, unless asked
- Code you move or merge keeps its error handling and validation
