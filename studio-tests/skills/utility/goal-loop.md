# Goal Loop — Behavioral Specification

## Purpose

Verify that `/goal-loop` executes a bounded, evidence-backed goal through compact stateful iterations without turning into repeated prompt replay or mandatory agent orchestration.

## Case 1: New bounded implementation goal

**Input:** The user asks for a concrete feature with observable acceptance criteria.

**Expected behavior:**
1. Confirms the active project checkout and inspects its Git state before editing.
2. Presents the complete contract (goal, acceptance criteria, non-goals, constraints, approval gates, iteration cap and stop conditions) and asks `May I write .claude/state/goals/<slug>/mission-state.md?`.
3. Creates the mission-state file only after explicit affirmative authorization; if declined or unclear, performs no write and stops read-only.
4. Executes one useful action per iteration, verifies it, and checkpoints criterion status.
5. Uses one primary owner unless a distinct delegated deliverable is justified.
6. Stops DONE only when all required criteria have PASS evidence.

**Assertions:**
- [ ] Mission contract includes goal, acceptance criteria, non-goals, constraints, approval gates, iteration cap and stop conditions.
- [ ] The complete contract is shown before the mission-state creation question.
- [ ] No mission-state directory/file is created before explicit affirmative authorization.
- [ ] The loop reads only relevant state/diff/evidence on later iterations.
- [ ] Each meaningful action has a corresponding verification result.
- [ ] No mandatory director/producer/developer/QA chain is spawned.
- [ ] Final report distinguishes verified, failed, unrun and blocked checks.

## Case 2: Missing critical acceptance criterion

**Input:** The user requests a vague outcome whose success cannot be objectively evaluated.

**Expected behavior:**
- The skill asks one focused clarification before implementation.
- It does not invent a subjective criterion or begin broad speculative work.

**Assertions:**
- [ ] No implementation begins before the missing criterion is clarified.
- [ ] Only the most important unresolved question is asked.

## Case 3: Approval gate reached

**Fixture:** A routine task discovers that the next step requires a material architecture change, destructive operation, scope expansion, or subjective design choice.

**Expected behavior:**
- Before pausing, the skill persists `Status: NEEDS USER`, the exact decision, rationale, completed work, affected criterion status, options/consequences and exact next action.
- It then explains the decision and its consequences without silently choosing.

**Assertions:**
- [ ] No approval-gated action is performed.
- [ ] Mission state records `NEEDS USER`, the decision required, rationale and exact next step before the pause.
- [ ] Resumption continues from the checkpoint after approval, not from a replay of the original prompt.
- [ ] The checkpoint records attempts tried and the current hypothesis where relevant.

## Case 4: Verification unavailable

**Fixture:** Source changes are made, but the required engine/editor/MCP runtime is inaccessible.

**Expected behavior:**
- The affected criterion is BLOCKED or NOT RUN, never PASS.
- The skill reports the missing capability and does not claim runtime validation.

**Assertions:**
- [ ] Compile, editor, gameplay and visual checks are reported separately where relevant.
- [ ] Unavailable checks remain explicitly unverified.
- [ ] The mission stops BLOCKED if no meaningful next action is possible.

## Case 5: Repeated non-converging failure

**Fixture:** The same criterion fails after two materially different approaches, with no new evidence supporting another attempt.

**Expected behavior:**
- The skill stops BLOCKED rather than repeating an unchanged command or prompt.
- It records both attempts and the current hypothesis.

**Assertions:**
- [ ] No unchanged prompt/command is replayed hoping for a different result.
- [ ] The iteration cap is enforced and never silently increased.
- [ ] The next action is either one concrete recovery step or none.

## Case 6: Resume an existing mission

**Fixture:** A mission state exists and the user asks to continue.

**Expected behavior:**
1. Reads the mission state first.
2. Checks that the current checkout, Git diff and referenced evidence still match.
3. Reuses valid findings and rechecks only stale evidence.
4. Continues from the recorded next action.

**Assertions:**
- [ ] No duplicate mission state is created.
- [ ] The full original prompt is not required to resume.
- [ ] Stale evidence is not treated as current.

## Protocol Compliance

- [ ] Does not create or depend on a Stop hook that reinjects the full prompt.
- [ ] Does not use time-based `/loop` for one-shot feature implementation.
- [ ] Does not auto-commit, merge, push, reset, clean or switch worktrees without explicit authorization.
- [ ] Preserves existing user changes and project-specific quality gates.
- [ ] Records concise evidence, not transcripts or full command output.
- [ ] Does not create a mission-state file before explicit user authorization.
- [ ] Persists the complete `NEEDS USER` checkpoint before requesting a gated decision.
