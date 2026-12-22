---
name: cross-review
description: >-
  Cross-review a GitHub pull request with two independent AI reviewers. Starts
  fresh Claude Code (`/code-review high`) and Codex (configured model, xhigh)
  sessions in parallel, gathers the PR's existing comments, then merges and
  de-dupes everything into one numbered report the user can act on ("fix 2, 5"),
  then interviews the user about each finding with a select list. Use whenever the user asks to cross-review, double-review, dual-review or get
  a second opinion on a PR, wants Claude and Codex (or "both models") to review
  PR #N, or gives a PR number with `claude` or `codex` to pick one reviewer. Not
  for a quick single-model review of the local diff, which `/code-review`
  handles alone.
---

# Cross review

Two different models catch different bugs. This skill runs each one as a fresh
session, so neither sees the other's take or this conversation. Your job is to
orchestrate, merge and report, not to review.

## Requirements

- Run inside the PR's git repo.
- `gh` installed and signed in for the repo's host.
- `claude` and/or `codex` on `PATH`.

The script checks all of these and exits with a message if one is missing. Relay
that message and stop.

The interview (step 5) needs a structured question tool. Codex has
`request_user_input` in Default mode only with
`features.default_mode_request_user_input = true` in its `config.toml`. Without
a tool, the user replies in free text.

## Inputs

- **PR number** (required). If the user gave none, ask for it.
- **Reviewer** (optional): `claude` or `codex` runs only that one. Default: all
  installed reviewers.

Examples: `/cross-review 123`, `/cross-review 123 codex` (Claude Code),
`$cross-review 123 codex` (Codex), "cross-review PR 123, claude only".

## 1. Run the reviews

Resolve `scripts/run_reviews.sh` relative to the directory containing this
`SKILL.md`. Use the script's quoted absolute path in the command below. Keep the
PR's repository as the working directory.

```bash
bash scripts/run_reviews.sh <pr> [claude|codex]
```

- It takes 2-30 minutes, depending on PR size. In Claude Code, run it in the
  background and wait for the completion notice. In Codex, give it a long
  timeout (40 min). Polling wastes tokens.
- It needs network and starts other agent CLIs, so run it outside the sandbox
  (Claude Code: disable the sandbox for this command; Codex: request escalated
  permissions). Sandboxed, it fails on network or auth.
- Don't review the PR yourself while waiting. Independent reviewers are the
  point.

Output is one status line per reviewer, then `out: <dir>`:

- `ok`: output is in `<dir>/<reviewer>.md`.
- `failed (exit N)` or `failed (no review output)`: read the last lines of
  `<dir>/<reviewer>.log`, tell the user why, and continue with the other
  reviewer.
- `skipped (not installed)`: mention it in the report header.
- `note: local HEAD is not the PR head.`: Codex read surrounding files from a
  different checkout. Be skeptical of Codex findings that depend on code outside
  the diff.

Use reviewer findings only from reviewers marked `ok`. If every reviewer fails,
report that the review could not be completed and stop.

## 2. Read the outputs

| File                   | Contents                                                                                                                                               |
| ---------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `claude.md`            | Claude's `/code-review` findings, usually a JSON array: `file`, `line`, `summary`, `failure_scenario`, `severity` (`important`, `nit`, `pre_existing`) |
| `codex.md`             | Codex's numbered findings. Ignore stray shell error lines (e.g. `setpgid`)                                                                             |
| `pr.json`              | Title, URL, branches, conversation `comments`, `reviews` (body + state)                                                                                |
| `inline_comments.json` | Inline review comments, an array of pages. Each has `path`, `line`, `body`, `user.login`, `in_reply_to_id`                                             |

## 3. Merge and de-dupe

- **Duplicates**: same file and area, same root cause, even if worded
  differently. Merge them into one item, keep the clearer wording, and list
  every source.
- **Agreement** between reviewers means higher confidence; the sources show it.
  Keep single-source findings too. One reviewer missing something is why we run
  two.
- **Existing comments**: tag a finding someone already raised `on PR @login`.
  Add real issues from comments that no reviewer found, with source
  `on PR @login`. Leave out praise, answered questions, and bot boilerplate (CI
  status, coverage summaries). If the thread shows the issue was fixed, drop it.
- **Doubtful findings**: check the code. Drop one only when the code clearly
  disproves it, and list drops in one line under the report. The user should be
  able to trust the list without re-checking every item.
- **Severity**: `high` = wrong behavior, data loss, security. `med` = likely bug
  or missing handling. `low` = minor. When sources disagree, take the higher.
  Claude's `important` maps to `high` or `med` and `nit` maps to `low`. Tag
  `pre_existing` items `(pre-existing)`, since the PR didn't cause them.

## 4. Report

Print this, most severe first, one line per item where possible:

```text
PR #123 - <title>
Reviewers: claude (high) ok, codex (xhigh) ok | PR comments: 4

1. [high] src/a.ts:42 - Null deref when `user` is missing. (claude, codex)
2. [med]  src/api.ts:10 - Retry loop never backs off. (codex; on PR @alice)
3. [low]  README.md:5 - Wrong flag name. (on PR @bob)

Dropped: codex "unused import" in b.ts (import is used on line 8).
Reply with numbers to act on, e.g. "fix 1, 3" or "reply to 2".
```

No preamble or closing summary. Keep the numbers stable for the rest of the
conversation so the user can refer to them. If nothing survives, print the
header and `No findings.`

## 5. Interview

Right after the report, ask about every finding, most severe first, with the
runtime's structured question tool (`AskUserQuestion` in Claude Code,
`request_user_input` in Codex). Without one, stop after the report.

- One question per finding, at most 3 per call (the Codex limit).
- Header: `#N [sev]`. Question: the finding's report line, so it reads alone.
- Options: `Fix`, `Skip`, `Discuss`. Mark the one you'd pick `(Recommended)`.
  Don't add "Other"; the tool adds a free-text choice. Treat free text, such as
  "reply on PR", as the user's call for that item.
- An unanswered item counts as `Skip`.
- After all batches, explain each `Discuss` item with evidence from the code,
  then ask `Fix` or `Skip` for it.
- Print one line, e.g. `Fix: 1, 3 | Skip: 2 | Reply: 4`, then run step 6 for
  every item without asking again.

## 6. Act on the user's calls

- **"fix N"**: make sure the PR's `headRefName` branch is checked out. If not,
  and the working tree has uncommitted changes, stop and ask, because a checkout
  would mix them in. Otherwise run `gh pr checkout <pr>`. Make the smallest fix,
  run the relevant tests if they are cheap, and commit with a Conventional
  Commit message (one commit per item unless the user says otherwise). Don't
  push until the user says so.
- **"reply to N"** or **"comment on N"**: draft the comment and show it. Always
  show a comment preview before posting any comments or replies. Post it only
  after the user approves (`gh pr comment`, or `gh api` for an inline reply).
  Comments are public and posted as the user.
- **"skip N"**: acknowledge it and move on.
