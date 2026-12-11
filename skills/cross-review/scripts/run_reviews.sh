#!/usr/bin/env bash
#
# Runs fresh Claude and/or Codex review sessions on a PR in parallel and saves
# the PR's existing comments next to their output.
#
# Usage:
#   run_reviews.sh <pr-number> [claude|codex]
#
# Prints one status line per reviewer, then `out: <dir>`. The dir holds
# pr.json, inline_comments.json, claude.md, codex.md and a .log per reviewer.
set -euo pipefail

readonly EX_USAGE=64
readonly CLAUDE_LEVEL="high"
readonly CODEX_MODEL="gpt-6.2-astra"
readonly CODEX_EFFORT="xhigh"
readonly PR_FIELDS="number,title,body,url,baseRefName,headRefName,headRefOid,comments,reviews"

REVIEWERS=(claude codex)
CLAUDE_ALLOWED=(Read Grep Glob Agent "Bash(gh *)" "Bash(git *)")
CLAUDE_DENIED=(Edit Write NotebookEdit)

die() {
  echo "$1" >&2
  exit "${2:-1}"
}

pr="${1:-}"
only="${2:-}"

[[ "$pr" =~ ^[0-9]+$ ]] \
  || die "usage: run_reviews.sh <pr-number> [claude|codex]" "$EX_USAGE"

case "$only" in
  "" | claude | codex) ;;
  *) die "unknown reviewer: $only (expected claude or codex)" "$EX_USAGE" ;;
esac

git rev-parse --is-inside-work-tree >/dev/null 2>&1 \
  || die "Not a git repository. Run this from the PR's repo."

command -v gh >/dev/null \
  || die "gh CLI not found. Install it and run 'gh auth login'."

# Installed reviewers, limited to the one asked for, if any.
selected=()
skipped=()
for tool in "${REVIEWERS[@]}"; do
  [[ -n "$only" && "$tool" != "$only" ]] && continue

  if command -v "$tool" >/dev/null; then
    selected+=("$tool")
  else
    skipped+=("$tool")
  fi
done

((${#selected[@]})) \
  || die "No reviewer CLI found (need ${only:-claude or codex} on PATH)."

out=$(mktemp -d "${TMPDIR:-/tmp}/cross-review-$pr.XXXXXX")

# Existing conversation and inline review comments, used for de-duping.
gh pr view "$pr" --json "$PR_FIELDS" >"$out/pr.json"
gh api "repos/{owner}/{repo}/pulls/$pr/comments" --paginate --slurp \
  >"$out/inline_comments.json"

run_claude() {
  # Unset so the child does not think it is nested in this session.
  env -u CLAUDECODE claude -p "/code-review $CLAUDE_LEVEL $pr" \
    --allowedTools "${CLAUDE_ALLOWED[@]}" \
    --disallowedTools "${CLAUDE_DENIED[@]}" \
    </dev/null >"$out/claude.md" 2>"$out/claude.log"
}

run_codex() {
  local about prompt
  about=$(gh pr view "$pr" --json title,body -q '"# " + .title + "\n\n" + .body')

  prompt=$(
    cat <<EOF
Review pull request #$pr. Its unified diff is on stdin. Repository files are
readable for context, but the checkout may not be the PR head: trust the diff.

$about

Report only real problems: bugs, security issues, broken behavior, missing
error handling, risky untested logic. No praise, no style nits.

Output a numbered list, most severe first, one item per line:
N. [high|med|low] path:line - Issue. Why it matters.

If nothing is worth fixing, output exactly: No findings.
EOF
  )

  # Diff goes in on stdin because the read-only sandbox has no network.
  gh pr diff "$pr" | codex exec -m "$CODEX_MODEL" \
    -c "model_reasoning_effort=$CODEX_EFFORT" \
    -s read-only --ephemeral -o "$out/codex.md" "$prompt" \
    >"$out/codex.log" 2>&1
}

pids=()
for tool in "${selected[@]}"; do
  "run_$tool" &
  pids+=("$!")
done

ok=0
for i in "${!selected[@]}"; do
  tool="${selected[$i]}"
  status=0
  wait "${pids[$i]}" || status=$?

  if ((status != 0)); then
    echo "$tool: failed (exit $status), see $out/$tool.log"
  elif LC_ALL=C grep -qs '[^[:space:]]' "$out/$tool.md"; then
    echo "$tool: ok"
    ok=$((ok + 1))
  else
    echo "$tool: failed (no review output), see $out/$tool.log"
  fi
done

for tool in ${skipped[@]+"${skipped[@]}"}; do
  echo "$tool: skipped (not installed)"
done

head_sha=$(gh pr view "$pr" --json headRefOid -q .headRefOid)
[[ "$(git rev-parse HEAD 2>/dev/null || true)" == "$head_sha" ]] \
  || echo "note: local HEAD is not the PR head."

echo "out: $out"
((ok > 0))
