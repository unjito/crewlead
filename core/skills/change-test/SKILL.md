---
name: change-test
description: "crewlead: test a draft PR's UI in a real browser from a fresh context. Use with a PR number, e.g. `change-test 34`."
---
<!-- Managed by crewlead — edit it in the crewlead repo, not here. -->
The tester must work from a **fresh context**: it did not write the plan or the
code. Input: a PR number; if there is none, ask for it. Only for a PR whose
plan has a `### UI test` section with `needed: yes`; for any other PR say there
is nothing to test on screen and stop.

Pick the first that applies:

1. **This conversation has no earlier work on this PR or its issue.** You are
   already fresh: act as the tester and follow `.ai/flow/agents/tester.md`
   exactly, under the rules in `AGENTS.md`.
2. **Your tool can start a subagent with an empty context** (Claude Code can).
   Start one with this prompt, and nothing about this conversation:
   > You are the tester agent. Follow `.ai/flow/agents/tester.md` exactly,
   > under the rules in `AGENTS.md`, for PR #<pr>. Return the result you posted
   > and the route you took.

   Then relay its result to the person in two or three lines.
3. **Otherwise:** do not test here. Tell the person to open a **new chat** in
   this repository and run `change-test <pr>` there.
