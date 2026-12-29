---
name: tidy-up
description: >-
  Finds small improvements in a codebase, then applies the ones the user picks.
  Covers simpler or faster code, DDD drift, dead code, removable dependencies,
  and stale comments. Use when asked to "tidy up this repo", "clean up the
  codebase", "find dead code", "remove unused dependencies", or "find
  improvements and fix them". Not for reviewing a PR or diff, hunting bugs, or
  large redesigns.
---

# Tidy up

Find improvements that leave the codebase smaller or clearer, prove each one,
and fix only what the user picks. A short list the user can trust beats a long
one they have to check.

Don't edit files before step 5 is done.

## 1. Scope

- Cover the whole repo, or the folder or check the user names ("just dead
  code"). Skip generated and vendored code.
- Read the repo's agent instructions, README, manifests, and entry points. The
  repo's own conventions win over this skill.
- Find the test, type-check, and lint commands. Run them once and record the
  result as the baseline.
- In a big repo, go deep on the code that changes most (`git log`) and say what
  you didn't read.

## 2. Scan

| Check        | Look for                                                                                                            | Leave alone                                                                                     |
| ------------ | ------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------- |
| Optimize     | Near-copies, needless nesting or wrappers, code the standard library already covers, repeated work in loops         | Micro-tuning. Anything that needs a cache, a new layer, or harder code                          |
| DDD          | Business rules in controllers, UI, or adapters. One concept with two names. Domain code that imports infrastructure | Repos with no real domain, such as scripts, config, and thin wrappers                           |
| Dead code    | Unused symbols and files, unreachable branches, flags that never change                                             | Public API of a published package                                                               |
| Dependencies | Unused packages. Packages used so little that one short function, or the standard library, replaces them            | Replacing crypto, auth, date, parsing, i18n, or accessibility packages with your own code       |
| Comments     | Comments that are wrong, or that repeat the code                                                                    | Comments that explain why, licenses, lint directives, public API docs, TODOs that cite a ticket |

## 3. Prove

Drop any finding you can't prove.

- **Optimize**: name what stays the same and why the result is no more complex.
  A speedup that makes the code harder to read is not a finding.
- **DDD**: the rule and its proper home must both exist today, so the fix only
  moves, renames, or deletes code. If the fix needs a new layer, port, or
  pattern, put it under `Listed only`.
- **Dead code**: search the whole repo for the name, even when the scope is one
  folder. Include tests, config, templates, and scripts. Then look for dynamic
  use: names built from strings, reflection, plugin folders, dependency
  injection, and framework conventions such as file-based routes. Code used only
  by its own test is dead, and the test goes with it.
- **Dependencies**: check imports, package scripts, config files, plugins loaded
  by name, command-line use, CI, and peer dependencies.
- **Comments**: compare the comment with the code. If they disagree, check
  `git blame`, callers, and tests to see which one is wrong. The comment may
  describe the intended behavior and the code may be the bug. If so, it isn't a
  stale comment. Put it under `Listed only` as a possible bug.

Put any other bug you notice under `Listed only` too. Don't fix bugs here.

## 4. Report

Print this, one line per finding where possible:

```text
Tidy-up: src/ (142 files) | tests: green | not read: src/generated/

1. [safe]  package.json - `chalk` has no imports, script, or config use. Remove.
2. [safe]  src/seat.ts:12, src/venue.ts:8 (+4) - Comments repeat the code. Remove.
3. [check] src/search.ts:40 - Sorts the list on every loop pass. Sort once before it.
4. [check] src/api/bookings.ts:88 - Overbooking rule in the controller. Move to `Booking`.

Listed only:
- `Venue` calls the SMTP client directly. Needs a new port.
- src/retry.ts:20 - Comment says 3 tries, code stops after 2. Possible bug.
```

- `safe` can't change behavior: comments, proven dead code, unused packages.
  `check` could, so a test must cover it.
- List `safe` first, then `check` by payoff.
- Merge small fixes of the same kind into one finding.
- Stop at 15 findings and say how many you left out.
- `tests` is `green`, `red`, or `none`.
- If nothing survives, print the header and `Nothing worth changing.` Never pad
  the list.

## 5. Interview

Right after the report, ask about every numbered finding with the runtime's
structured question tool (`AskUserQuestion` in Claude Code, `request_user_input`
in Codex). Without one, ask the user to reply with numbers, e.g. "fix 1, 3", and
wait.

- One question per finding, at most 3 per call.
- Header: `#N [safe]` or `#N [check]`. Question: the finding's report line, so
  it reads alone.
- Options: `Fix`, `Skip`, `Discuss`. Mark the one you'd pick `(Recommended)`.
- An unanswered finding counts as `Skip`.
- Explain each `Discuss` finding with evidence from the code, then ask `Fix` or
  `Skip` for it.

Print one line, e.g. `Fix: 1, 3 | Skip: 2, 4`, then start fixing.

## 6. Fix

Before the first fix:

- If the working tree has uncommitted changes, stop and ask. A commit or an undo
  could catch the user's work.
- On the default branch, create a branch.

Then take one finding at a time, in report order:

1. For a `check` finding, find a test that covers the behavior. If there is
   none, write a small one and see it pass on the current code first. If the
   baseline is red, skip `check` findings and say why.
2. Make the smallest change. Update the callers, tests, docs, and lockfile it
   affects. Use the package manager to remove a package.
3. Run the baseline commands. If anything fails that passed before, undo this
   fix only, note why, and go on to the next finding.
4. Commit it alone with a Conventional Commit message, unless the repo uses
   another style.

If a fix grows past what the report described, undo it and tell the user. Don't
push or open a PR unless asked.

Finish with:

```text
Fixed: 1, 3 | Skipped: 2 | Failed: 4 (booking test broke, undone)
-212 lines, -1 dependency | tests: green | branch: chore/tidy-up
```
