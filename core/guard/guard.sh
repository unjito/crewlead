#!/usr/bin/env bash
# crewlead PR guard — rules that must hold whoever (person or AI agent)
# wrote the change. Run by .github/workflows/ai-guard.yml on every PR, with
# this script AND the config taken from the PR's BASE commit, so a PR cannot
# loosen the rules it is checked against.
#
#   BASE_SHA   the PR's base commit          (required)
#   HEAD_SHA   the PR's head commit          (required)
#   PR_LABELS  comma-separated PR labels     (optional)
#   CONFIG     path to project.yml           (default .ai/project.yml)
#
# Hard failures, each waivable by a person adding the named label:
#   1. A committed file under immutable_paths changed        [allow-immutable-edit]
#   2. Added lines in test files skip or focus a test         [allow-test-skip]
#   3. The number of test cases went down                     [allow-test-removal]
#   4. An `ai/*` PR is not a draft but has no PASS for its head commit  [none]
#      (set PR_NUMBER, PR_HEAD_REF, PR_DRAFT; needs `gh` and GH_TOKEN). The
#      reviewer's `<!-- crewlead:review … sha=<sha7> -->` comment must say
#      `**Verdict:** PASS` for the PR's current head, and for a UI plan the
#      tester's `<!-- crewlead:test … sha=<sha7> -->` must say `**Result:** PASS`.
#      GitHub Free has no branch protection, so this makes the check red beside
#      the merge button instead of blocking it.
# Soft signal: protected_paths touched → needs_lead_review=true in $GITHUB_OUTPUT.
set -euo pipefail

: "${BASE_SHA:?BASE_SHA is required}"
: "${HEAD_SHA:?HEAD_SHA is required}"
CONFIG="${CONFIG:-.ai/project.yml}"
LABELS=",${PR_LABELS:-},"
OUT="${GITHUB_OUTPUT:-/dev/null}"
failed=0

[[ -f "$CONFIG" ]] || { echo "::error::guard config not found: $CONFIG"; exit 1; }

# Items of a flat top-level YAML list: `key:` followed by `  - value` lines.
# Strips one pair of surrounding quotes and trailing comments.
yaml_list() {
  awk -v key="$1" '
    $0 ~ "^" key ":[[:space:]]*$" { inlist = 1; next }
    inlist && /^[^[:space:]#]/ { inlist = 0 }
    inlist && /^[[:space:]]+-[[:space:]]+/ {
      sub(/^[[:space:]]+-[[:space:]]+/, "")
      if ($0 ~ /^\x27/) { sub(/^\x27/, ""); sub(/\x27[[:space:]]*(#.*)?$/, "") }
      else if ($0 ~ /^"/) { sub(/^"/, ""); sub(/"[[:space:]]*(#.*)?$/, "") }
      else { sub(/[[:space:]]+#.*$/, "") }
      print
    }' "$CONFIG"
}

# A top-level scalar `key: value`, quotes stripped.
yaml_scalar() {
  awk -v key="$1" '
    $0 ~ "^" key ":[[:space:]]" {
      sub("^" key ":[[:space:]]+", "")
      if ($0 ~ /^\x27/) { sub(/^\x27/, ""); sub(/\x27[[:space:]]*(#.*)?$/, "") }
      else if ($0 ~ /^"/) { sub(/^"/, ""); sub(/"[[:space:]]*(#.*)?$/, "") }
      print; exit
    }' "$CONFIG"
}

join_regex() { paste -sd'|' -; }

has_label() { [[ "$LABELS" == *",$1,"* ]]; }

fail() {
  local waiver="$1"; shift
  if has_label "$waiver"; then
    echo "::warning::$* (waived by label '$waiver')"
  else
    echo "::error::$* — fix it, or a person adds the label '$waiver' to accept it."
    failed=1
  fi
}

range="$BASE_SHA...$HEAD_SHA"
immutable_re=$(yaml_list immutable_paths | join_regex)
protected_re=$(yaml_list protected_paths | join_regex)
test_case_re=$(yaml_scalar test_case_regex)
test_case_re=${test_case_re:-'^[[:space:]]*(it|test)(\.each\(.*\))?\('}
test_globs=()
while IFS= read -r g; do [[ -n "$g" ]] && test_globs+=("$g"); done < <(yaml_list test_globs)

# 1. Immutable paths: committed files may only be added.
if [[ -n "$immutable_re" ]]; then
  changed=$(git diff --name-only --diff-filter=MDR "$range" | grep -E "$immutable_re" || true)
  if [[ -n "$changed" ]]; then
    fail allow-immutable-edit "Committed files under an immutable path were changed: $(echo "$changed" | tr '\n' ' ')"
  fi
fi

if (( ${#test_globs[@]} > 0 )); then
  # 2. No new skipped or focused tests.
  #    JS/TS: it/test/describe.skip|only|todo, xit, fit … · Python: unittest
  #    and Django (@skip, @skipIf, @skipUnless, @expectedFailure, self.skipTest),
  #    pytest (mark.skip/skipif/xfail, pytest.skip/xfail) · Go: t.Skip.
  skip_re='(\b(it|test|describe)\.(skip|only|todo|skipIf|runIf)\b|\b(xit|xtest|xdescribe|fit|fdescribe)\(|@pytest\.mark\.(skip|xfail)|\bpytest\.(skip|xfail)\(|@(unittest\.)?(skip|skipIf|skipUnless|expectedFailure)\b|\.skipTest\(|\bt\.Skip\()'
  added=$(git diff -U0 "$range" -- "${test_globs[@]}" | grep -E '^\+[^+]' | grep -E "$skip_re" || true)
  if [[ -n "$added" ]]; then
    fail allow-test-skip "Added lines skip or focus tests:
$added"
  fi

  # 3. The test-case count must not drop. A count, not a proof: it catches a
  #    deleted test file or a gutted describe block. Count from where the PR
  #    branched (the merge-base), not the base's tip: tests merged into the
  #    base after the branch was cut are not the PR's to lose.
  count() { { git grep -hE "$test_case_re" "$1" -- "${test_globs[@]}" || true; } | wc -l | tr -d ' '; }
  fork=$(git merge-base "$BASE_SHA" "$HEAD_SHA" 2>/dev/null || echo "$BASE_SHA")
  base_n=$(count "$fork")
  head_n=$(count "$HEAD_SHA")
  echo "Test cases: base=$base_n head=$head_n"
  if (( head_n < base_n )); then
    fail allow-test-removal "Test cases went down from $base_n to $head_n"
  fi
fi

# 4. A PR that is ready for review needs a verdict for its head commit.
# Only the flow's own branches (ai/*) are checked; a draft is always fine.
if [[ "${PR_HEAD_REF:-}" == ai/* && "${PR_DRAFT:-}" == "false" && -n "${PR_NUMBER:-}" ]]; then
  repo="${GITHUB_REPOSITORY:-}"
  head7=$(git rev-parse --short=7 "$HEAD_SHA")
  # Comments from people with write access only: on a public repository anyone can comment.
  # Prints the latest one (any round) whose text matches the regex.
  latest() {   # <issue-or-pr number> <regex>
    local last="" b d
    while IFS= read -r b; do
      d=$(printf '%s' "$b" | base64 --decode 2>/dev/null || true)
      if grep -qE -- "$2" <<<"$d"; then last="$d"; fi
    done < <(gh api --paginate "repos/$repo/issues/$1/comments" \
      --jq '.[] | select(.author_association | IN("OWNER","MEMBER","COLLABORATOR")) | .body | @base64')
    printf '%s' "$last"
  }
  not_ready() { echo "::error::This PR is not a draft but $* — mark it a draft again ('gh pr ready $PR_NUMBER --undo'); only the reviewer marks it ready, after a PASS."; failed=1; }
  rev=$(latest "$PR_NUMBER" '<!-- (crewlead|ai-dev-flow):review')
  if ! grep -qE "<!-- (crewlead|ai-dev-flow):review[^>]*sha=$head7" <<<"$rev" || ! grep -q '^\*\*Verdict:\*\* PASS' <<<"$rev"; then
    not_ready "the reviewer has not passed its head commit $head7"
  else
    body=$(gh api "repos/$repo/pulls/$PR_NUMBER" --jq '.body // ""')
    issue=$(grep -ioE 'closes #[0-9]+' <<<"$body" | head -1 | grep -oE '[0-9]+' || true)
    plan=""
    [[ -n "$issue" ]] && plan=$(latest "$issue" '<!-- (crewlead|ai-dev-flow):plan')
    if grep -qE '^needed:[[:space:]]*yes' <<<"$plan"; then
      tst=$(latest "$PR_NUMBER" '<!-- (crewlead|ai-dev-flow):test')
      if ! grep -qE "<!-- (crewlead|ai-dev-flow):test[^>]*sha=$head7" <<<"$tst" || ! grep -q '^\*\*Result:\*\* PASS' <<<"$tst"; then
        not_ready "the plan needs a UI test and the tester has not passed its head commit $head7"
      fi
    fi
  fi
fi

# Protected paths → lead review.
touched=""
if [[ -n "$protected_re" ]]; then
  touched=$(git diff --name-only "$range" | grep -E "$protected_re" || true)
fi
if [[ -n "$touched" ]]; then
  echo "::notice::Protected paths touched — a lead review is required:"
  echo "$touched" | sed 's/^/  /'
  echo "needs_lead_review=true" >> "$OUT"
else
  echo "needs_lead_review=false" >> "$OUT"
fi

exit "$failed"
