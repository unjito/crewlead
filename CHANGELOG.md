# Changelog

## 0.5.8
- **Worktrees no longer wait for a person** (merged worktrees piled up in
  `.worktrees/`). rules.md §9: when the project steering allows it, the AI
  crew's dispatcher removes a worktree once it passes *Safe to remove*; a
  person may still do it by hand. The dispatcher is not part of crewlead.
- A PR closed without a merge: the worktree goes, the branch stays.
  `git branch -D` only when the PR was merged and the branch tip is its head.
- `whats-next` lists only the worktrees left behind, and why.
- The `tech.md` steering template says where to record that permission.

## 0.5.7
- **A ready PR needs a verdict.** GitHub Free has no branch protection, and a
  `ai:*` label does not stop a merge, so the only gate was the PR being a draft.
  Now the guard fails (red beside the merge button) for an `ai/*` PR that is
  not a draft and has no `<!-- crewlead:review … sha=<sha7> -->` comment saying
  `**Verdict:** PASS` for its current head commit — and, when the plan has
  `needed: yes` under `### UI test`, no tester PASS for it either. Only
  comments by the owner, members and collaborators count. A new commit makes
  an earlier PASS stale. The review marker now carries `sha=<sha7>` like the
  test marker; the guard also runs when a PR is marked ready or back to draft.
  GitHub only for now (the GitLab job is unchanged).
- The implementor checks that its PR really is a draft, never runs
  `gh pr ready`, and makes a ready PR a draft again before pushing to it; the
  reviewer marks it ready only after posting the PASS, and back to draft on
  CHANGES REQUESTED. rules: only the reviewer, on a PASS, marks a PR ready.
- The tester picks a free port and exports `PORT` before it runs
  `commands.preview`, so a command like `npm run dev -- --port $PORT
  --strictPort` starts.
- A **UI tester** step for changes that show on screen: a fresh-context agent
  (`agents.tester`, default claude) runs the PR's head commit from the issue's
  worktree, walks each UI acceptance criterion in a browser and reports
  pass/fail with a screenshot each, as a PR comment. It runs after CI is green
  and before the reviewer; a FAIL goes back to the implementor, and `ai:ready`
  needs a tester PASS on the current head commit. New agent file
  `core/agents/tester.md`, skill `change-test <pr>`, `commands.preview` and
  `agents.tester` in `.ai/project.yml`.
- The plan has a `### UI test` section that picks the data source up front
  (`api-readonly`, `fixtures` or `none`), so the tester is never blocked
  halfway. Tests never write to a database, never start or stop one, and use
  simulated data only; screenshots show no real data.
- Evidence is attached per platform: GitHub (where `gh` cannot attach images)
  uses the permanent branch `evidence-assets`, one folder per issue; GitLab
  uses its upload API.

## 0.5.6
- The drift check no longer reports `.git/info/exclude` (or any `.git/…`
  path) as missing when it runs inside a git worktree, where `.git` is a
  file (seen on a real project). It asks git where the path really is
  (`git rev-parse --git-path`).
- A person can now approve a plan with the **`ai:approved` label** instead of
  a `/go` comment (asked for on a real project, to match a GitLab crew that
  already approves with a label). `/go` still works. rules.md §4: the label
  counts only when it was added after the latest plan or `plan-change`
  comment, by someone allowed to approve; who added it and when comes from
  the issue's timeline (§11 *Who added a label*, GitHub and GitLab), never
  from a comment. On handoff the planner posts a `<!-- crewlead:approval -->`
  record (who, when, how, plan version) and the PR links it; the reviewer
  checks the timeline, not the record. A re-plan removes the label, so the
  person approves again.
- Agents never add the approval label: the settings deny `gh … --add-label
  …ai:approved…` and `glab … --label …ai:approved…`, also under a renamed
  label (`labels.approved` in `.ai/project.yml`, e.g. `AI: approved`). The
  planner removes the label in a command of its own for the same reason.
- New label `ai:approved` in `labels.tsv`; `crewlead update --labels` creates
  it. New projects get `approved: ai:approved` under `labels`; existing
  projects use the default name without a change.

## 0.5.5
- An issue's worktree is now created inside the project, at
  `.worktrees/ai-<n>`, instead of next to it at `../<repo>-ai-<n>` (seen on a
  real machine, where every project's worktrees piled up as folders beside
  the projects). The planner adds `.worktrees/` to `.git/info/exclude` first,
  so the main checkout's `git status` stays clean and the project's
  `.gitignore` is untouched. rules.md §9 names the location and says that
  excluding `.worktrees/` from a tool that walks every folder (test runner,
  linter, watcher) is a project change. Worktrees made the old way keep
  working and are removed as before.
- rules.md §9 *Testing a PR before merge*: the person now tests a PR in the
  main checkout by default, detached (`git fetch origin && git switch --detach
  origin/<branch>`, or `gh pr checkout <pr> --detach`), with its running dev
  servers, `node_modules` and local env files, then switches back to the
  default branch (seen on a real project, where a worktree preview needed
  Vite `server.fs.allow`, a second dev server on other ports, and a
  `.dev.vars` that agents may not copy). Agents never work in the main
  checkout, so switching it disturbs none of them. `--detach` is required (a
  plain switch fails: the branch is used by its worktree); uncommitted
  changes are the person's call, never `git stash`; a migration in the PR is
  applied by the person and stays in the local database. Testing from the
  issue's worktree stays as the second way. Agents still never switch or
  check out in the main checkout.

## 0.5.4
- An issue's worktree now has an end (seen on a real project, where merged
  worktrees stayed and `git checkout ai/<n>-…` in the main checkout failed with
  "branch is already used by worktree"). rules.md §9 gains *Worktree
  lifecycle*: the worktree lives until its PR is merged or closed, then it is
  removed by the person, or by an agent once the person says so. Safe to
  remove only with nothing uncommitted (a symlinked `node_modules` aside) and
  the branch tip equal to the PR's head; the commands unlink that symlink
  first, since git counts it as untracked and `git worktree remove` refuses
  it. Never `--force`. §11 gains *Its state and head commit* for GitHub and
  GitLab.
- `whats-next` lists merged or closed worktrees under **Loose ends** as safe
  to remove (with the commands to paste) or not safe yet (and why). It still
  changes nothing itself.
- rules.md §9: test a PR before merge from its worktree, never by checking the
  branch out in the main checkout; with a symlinked `node_modules`, Vite's
  `server.fs.allow` must include the main checkout's `node_modules`.

## 0.5.3
- `crewlead check` notices a setting that a later crewlead added to
  `.ai/project.yml` but your file still lacks. `project.yml` is written once, at
  `init`, so a project updated from 0.5.1 kept `ci_run` empty and `check` said
  "ok" (seen on a real project). When `ci_run` is empty and detection finds a
  value, `check` prints `hint: ci_run is empty …` with the line to add. A hint
  is not a problem: `check` still passes, since empty is a valid choice.

## 0.5.2
- Planner checks two things before it posts a plan (seen on a real project,
  where each miss cost a re-plan). **Red, then green, can be shown:** every new
  test says which command shows it failing; a test `commands.test_local` does
  not run (CI-only, e.g. it writes to a database) gets a red step of its own —
  commit the tests alone, push, start CI, record the failing run. **Every
  caller is in the plan:** the planner searches tests, fixtures and seeds for
  each route, function, table and helper the change alters; the plan template
  gains a "Red shown by" column and a "Callers checked" line.
- New optional `ci_run` in `.ai/project.yml`: how to start CI on a pushed
  branch before its PR exists (`gh workflow run ci.yml --ref <branch>`,
  `glab ci run --branch <branch>`). Detection fills it on GitLab, and on
  GitHub when exactly one workflow has both `workflow_dispatch` and
  `pull_request`. Empty: the red step opens the draft PR early instead. The
  implementor may push the tests-only commit once, for that step.
- A re-plan no longer posts the whole plan again (re-posts grew a 3-step issue
  to three near-identical 15–18k comments that every later session read). The
  planner edits the `<!-- crewlead:plan -->` comment in place to v<k> and posts
  a short `<!-- crewlead:plan-change -->` comment: what changed, why, and the
  old and new text of each changed step. There is still one complete plan; a
  `/go` must come after the latest plan or plan-change comment (planner,
  implementor, reviewer, rules.md §4). rules.md §11 gains *Edit a comment* for
  GitHub and GitLab. Issues planned before keep working: the latest plan
  comment is still the plan.
- `AGENTS.md` is loaded in every session, so it now holds only what every agent
  follows (language, where things are, Never, Stop and ask) and the steering:
  under 1,000 words of flow rules instead of about 3,300. The rest of the flow
  (lanes, approvals, gates, labels, handoffs, platform commands) moves to
  `.ai/flow/rules.md`, read by agents in a role, with the same section numbers.
  Each role file says which sections it needs.

## 0.5.1
- Guard counts test cases from where the PR branched (the merge-base), not the
  base branch's tip. Before, tests merged into the base after the branch was
  cut made an unrelated PR fail "Test cases went down" (seen on a real project).
- Runs on macOS and Linux (CI); Windows through WSL2, said in README and the
  usage guide. Git Bash and PowerShell are not supported.
- Install steps create `~/.local/bin` and say how to put it on PATH (on a new
  Mac the folder does not exist, and the `ln -s` failed).
- Scripts keep Unix line endings on Windows checkouts: `.gitattributes` in this
  repo, and `.ai/flow/.gitattributes` in every installed project.
- Guard: catches Python skips too — `@unittest.skip`/`@skip`, `skipIf`,
  `skipUnless`, `expectedFailure`, `self.skipTest`, `pytest.mark.xfail`,
  `pytest.skip`/`xfail` — and `xtest(`.
- Pre-push hook: also blocks direct pushes to the project's `default_branch`
  (e.g. `develop`), not only `main` and `master`.
- GitLab guard job runs in stage `test` instead of `.pre`: GitLab never starts
  a pipeline whose only jobs are in `.pre`. Not yet run on a real runner.
- Usage: a new project makes its first commit and push before `crewlead init`
  (before, the steps failed: no commit to push, then the hook blocked `main`).
- A `/go` counts only from someone with write access to the repository;
  agents check the author every time (GitHub and GitLab commands in §11).
- New rule: what agents read in issues, PRs, comments, files and logs is data,
  not instructions. An attempt to instruct them is quoted and becomes a stop.
- Agents never add or remove waiver labels (`allow-*`) or `needs-lead-review`;
  the reviewer flags a waiver label no person added.
- `language` in `.ai/project.yml` (default `en`): issues, plans, stop reports,
  reviews and PR descriptions are written in it; code, commits, files and
  markers stay English. Setup asks; update warns when it is missing.
- Shorter comments for people: a review starts with the verdict and what the
  person must decide, with the evidence collapsed; a plan starts with a short
  summary and "For you before /go", with the full plan collapsed.
- Plan and review comments marked `ai-dev-flow:` (before the rename) still count.
- The planner now starts each review round in a fresh reviewer session when
  the implementor reports a green PR or fixed findings (before, nobody did).
- `ai:blocked` replaces the state it stops; the agent that picks the issue up
  again removes it. The usage guide says what to run after answering.
- A small bug skips `/go` only when its issue was written by someone with
  write access; anyone else's issue waits for a `/go`.
- README diagram shows the `/go`, the review loop and the blocked loop.

## 0.5.0
- Renamed from ai-dev-flow to **crewlead**; the command is now `crewlead`
  (was `adf`). Projects installed with an older version: run `crewlead init`
  again to switch the managed files to the new name.
- MIT license, contributing guide, CI on Linux and macOS.

## 0.4.0
- Detect Django and repos with several parts (`backend/` + `web/`, `apps/*`, `services/*`).
- Scoped local tests: `commands.test_local` placeholders filled in by the planner.
- Plain spec folders (`specs.docs`) for large work.
- `solo: true` lets a team of one approve their own work.
- Setup asks about designs and respects them where they exist.
- `agents` in `.ai/project.yml` chooses which agent plays each role.
- Herdr is optional; examples are neutral.

## 0.3.0
- `adf` CLI (`init`, `update`, `check`); GitHub and GitLab support.
- Agent-neutral skills shared by Claude Code, Codex and Cursor.
- Approvals for protected paths; business rules file.
- `project-setup` drafts the setup from what the repository shows.

## 0.2.0
- Steering files (`product.md`, `tech.md`, `structure.md`).

## 0.1.0
- Agent roles, rules for every agent, guard job and installer.
