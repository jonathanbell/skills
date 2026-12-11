#!/usr/bin/env bash
#
# Self-check for run_reviews.sh. Uses stub gh, claude and codex on a minimal
# PATH, so no network or real reviews.
#
# Usage:
#   test_run_reviews.sh
set -euo pipefail

readonly EX_USAGE=64
readonly BASE_PATH="/usr/bin:/bin"

script="$(cd "$(dirname "$0")" && pwd)/run_reviews.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

fail() {
  echo "FAIL: $1" >&2
  exit 1
}

stub() {
  printf '#!/bin/bash\n%s\n' "$2" >"$1"
  chmod +x "$1"
}

# Stub dirs: "both" has every CLI, "none" has only gh.
mkdir -p "$tmp/both" "$tmp/none" "$tmp/repo" "$tmp/nogit"
for dir in both none; do
  stub "$tmp/$dir/gh" 'echo "{}"'
done
stub "$tmp/both/claude" 'echo "1. [low] a.sh:1 - Stub."'
stub "$tmp/both/codex" '
while (($#)); do [[ "$1" == -o ]] && out="$2"; shift; done
cat >/dev/null
echo "1. [low] a.sh:1 - Stub." >"$out"'
git init -q "$tmp/repo"

# Runs the script from <cwd> with stub dir <bin> first on PATH.
run() {
  local cwd="$1" bin="$2"
  shift 2
  (cd "$cwd" && GIT_CEILING_DIRECTORIES="$tmp" TMPDIR="$tmp" \
    PATH="$tmp/$bin:$BASE_PATH" "$BASH" "$script" "$@" 2>&1)
}

out_dir() {
  sed -n 's/^out: //p' <<<"$1"
}

# Bad PR number.
status=0
run "$tmp/repo" both abc >/dev/null || status=$?
((status == EX_USAGE)) || fail "bad PR number should exit $EX_USAGE"

# Not a git repo.
if output=$(run "$tmp/nogit" both 1); then fail "no git repo should fail"; fi
[[ "$output" == *"Not a git repository"* ]] || fail "no git repo message"

# No reviewer installed.
if output=$(run "$tmp/repo" none 1); then fail "no reviewer should fail"; fi
[[ "$output" == *"No reviewer CLI found"* ]] || fail "no reviewer message"

# Both reviewers.
output=$(run "$tmp/repo" both 1) || fail "both: $output"
dir=$(out_dir "$output")
for file in pr.json inline_comments.json claude.md codex.md; do
  [[ -s "$dir/$file" ]] || fail "both: missing $file"
done

# Codex only.
output=$(run "$tmp/repo" both 1 codex) || fail "codex only: $output"
dir=$(out_dir "$output")
[[ -s "$dir/codex.md" ]] || fail "codex only: missing codex.md"
[[ ! -e "$dir/claude.md" ]] || fail "codex only: claude.md should not exist"

# A reviewer can exit successfully without writing its report.
stub "$tmp/both/codex" 'cat >/dev/null'
output=$(run "$tmp/repo" both 1) || fail "partial success: $output"
[[ "$output" == *"codex: failed (no review output)"* ]] || fail "missing Codex report"
[[ "$output" == *"claude: ok"* ]] || fail "valid Claude report"

# Claude's redirected stdout can also be empty or contain only whitespace.
for body in ':' 'printf " \t\n"'; do
  stub "$tmp/both/claude" "$body"
  if output=$(run "$tmp/repo" both 1); then fail "no usable reviews should fail"; fi
  [[ "$output" == *"claude: failed (no review output)"* ]] || fail "blank Claude report"
done

echo "PASS"
