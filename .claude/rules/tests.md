---
paths:
  - "test/**"
  - "supabase/tests/**"
---

# Test rules

- A sprint's "Done when" list, in its plan in `docs/sprints/` (or its entry in `docs/plan/sprint-plan.md` for a sprint without one), is the test plan. Each line is a test, or a written step for a real phone.
- Database tests sign in as the seven test people and cover the member, the non-member and the signed-out caller.
- Control the clock, the time zone and randomness in tests.
- Never weaken a test to make it pass.
