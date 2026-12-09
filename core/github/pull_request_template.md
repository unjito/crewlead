<!-- Managed by crewlead — edit it in the crewlead repo, not here. -->
Closes #

**Approved:** <!-- link to the approval on the issue (the crewlead:approval record or the /go comment), or "A3 — no approval needed" -->

## What and why
<!-- One or two sentences. Bug: the root cause. -->

## AC → tests
| AC | Test (file › name) | Result |
|---|---|---|
| AC-1 | | ✅ |

## Bug: failing before, passing after
<!-- Delete for non-bugs. Paste the reproduction test failing on the unfixed code. -->

## Deviations from the plan
<!-- "None", or each change from the plan comment and why. -->

## Verified locally
```
<commands run and their result>
```

## UI test
<!-- "n/a" when the plan has no UI test section. Otherwise the tester posts its report as a PR comment; link it here once it exists. -->

## Risk
<!-- Protected paths, business rules or decisions touched, and what a reviewer should look at. "None" is fine.
     If behaviour, a decision or the code map changed: which .ai/steering file was updated. -->

## Definition of Done
- [ ] Every AC has a passing test (or a stated manual check)
- [ ] Bug: the reproduction test failed before the fix
- [ ] UI test PASS on the head commit (UI plans only)- [ ] CI green (lint, typecheck, tests, build, guard)
- [ ] Docs / ADRs updated where behaviour or a decision changed
