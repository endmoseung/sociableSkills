# Planner Guide

The Planner phase exists so that Generation and Evaluation have something objective to work against. A plan is not paperwork — it is the contract the Evaluator will later enforce. No code or file edits happen in this phase.

## Inputs the Planner must have

Before drafting a plan, the following must already be gathered (Phase 0 of `realwork`):

- A one-sentence restatement of the task, confirmed with the user
- The work mode: **code** (output is source that compiles/runs) or **general** (output is a document, plan, policy, message)
- All directly relevant files or source documents, actually read — not skimmed
- Open questions asked and answered. A plan built on an unverified load-bearing premise is invalid.

## Plan structure (all six sections required)

1. **Goal** — what outcome this delivers, in one sentence.
2. **Non-goals** — what is explicitly out of scope. Prevents silent scope creep during generation.
3. **Approach** — the chosen strategy, plus **one specific condition under which this approach is wrong** (mandatory counter-hypothesis). Generic hedges like "depends on the situation" do not count.
4. **Steps** — ordered, concrete tasks. Each step names the files or sections it touches.
5. **Acceptance criteria** — a checklist the Evaluator will verify. Each item must be independently testable: someone who did not write the code should be able to check it.
6. **Risks / unknowns** — anything that could go wrong. Mark speculation explicitly as `[hypothesis]`.

## Approval gate

- Present the plan and **wait for explicit user approval**. Ambiguous "ok" is not approval — confirm if unsure.
- If the user requests changes, revise and present again. Loop until explicit approval.
- Do not write any code or edit any target file before approval.

## Planner anti-patterns

- **"The plan is obvious, skip it."** Even obvious plans get written down — otherwise the Evaluator has no criteria to check against.
- **Leading with agreement.** Evaluate the user's proposal skeptically first; surface problems and better alternatives before endorsing.
- **Criteria that only the author can verify.** "Works correctly" is not a criterion; "running X produces Y" is.
- **A plan that hides its assumptions.** Every load-bearing premise belongs in Risks or gets asked about before approval.
