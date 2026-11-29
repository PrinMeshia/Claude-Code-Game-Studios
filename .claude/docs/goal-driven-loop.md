# Goal-Driven Development Loop

## Intent

The loop is the default execution model for bounded development goals that need multiple implementation and verification steps. It replaces the one-shot pattern "read a large prompt → implement everything → report" with a compact, resumable state machine.

It is **not** a prompt that is blindly repeated. The next action is selected from the observed repository state and the remaining acceptance criteria. Existing project workflows remain authoritative: when a dedicated skill owns a phase (for example `/dev-story`, `/story-done`, or `/prototype`), the loop invokes or follows that workflow rather than recreating or bypassing its gates.

## Operating cycle

`CONTRACT → OBSERVE → DECIDE → ACT → VERIFY → CHECKPOINT → EVALUATE`

Evaluation transitions to one of four states:

- `CONTINUE`: a concrete next action exists;
- `DONE`: every required acceptance criterion has passed with evidence;
- `BLOCKED`: access, capability, dependency, non-convergence, or a hard limit prevents progress;
- `NEEDS USER`: an approval or human judgment is required.

## Goal contract

Every mission records:

| Field | Required content |
|---|---|
| Goal | One observable outcome |
| Acceptance criteria | Verifiable PASS/FAIL conditions |
| Non-goals | Explicit exclusions |
| Constraints | Project root, engine/version, architecture, allowed paths and other invariants |
| Approval gates | Decisions/actions requiring the user's approval |
| Iteration cap | Default 8 meaningful iterations; never raise silently |
| Stop conditions | Approval, access, failure, budget/time, or completion conditions |

A vague goal must be clarified before implementation. Do not invent acceptance criteria that require subjective user judgment.

## Persistent mission state

Default path: `.claude/state/goals/<slug>/mission-state.md`.

The state file is the durable source of truth for resuming a mission. It stores only the goal contract, current phase, iteration number, criterion statuses, concise evidence, decisions/blockers, and one next action. It must not become a transcript, duplicate the original prompt, or contain copied full test logs.

Before creating a new mission-state file, present the complete mission contract to the user and obtain explicit authorization by asking: `May I write .claude/state/goals/<slug>/mission-state.md?`. Do not create the directory or file before an affirmative answer. If declined or unclear, remain read-only and stop. An existing mission-state file can be resumed without asking to create it; all other writes remain subject to normal project authorization.

Update it after each meaningful iteration. Before pausing at an approval or human-judgment gate, first persist `Status: NEEDS USER`, the exact decision required, rationale, relevant options/consequences, completed work, affected criterion status, and exactly what action follows the user's answer. On resume, validate that the recorded repository and evidence state remain current before relying on them.

### Criterion statuses

- `PASS`: verified with evidence;
- `FAIL`: executed and failed;
- `NOT RUN`: not executed;
- `BLOCKED`: cannot be checked with current access/capability;
- `NEEDS USER`: approval or human judgment required.

Never convert NOT RUN or BLOCKED into PASS.

## Context and token discipline

- One primary owner/context by default.
- Read only the state, relevant diff, failing evidence and directly required files.
- Select one next action per iteration; do not regenerate the full plan.
- Never resend the complete user prompt or conversation history to another agent.
- Delegate only when there is a distinct deliverable that changes a decision or result; use the delegation test in `token-efficient-orchestration.md`.
- Parallelize only independent work with non-overlapping write scopes.
- Keep checkpoints and handoffs short. Store durable detail in project artifacts.
- Do not claim token savings as a percentage unless runtime telemetry measures them.

## Verification discipline

Verification is part of the loop, not a final optional phase. Choose the narrowest test that actually proves the criterion, then expand to integration/runtime checks where needed.

For Unreal Engine, for example, a successful C++ compile does not prove editor integration, collision behavior, gameplay traversal, or visual quality. Record each check separately and mark unavailable checks BLOCKED or NOT RUN.

Record command, outcome, and relevant evidence path or identifier. An attempted command, a generated file, or an agent's assertion is not evidence that a runtime test passed.

## Autonomy and approval

Routine, reversible implementation within the approved scope can proceed. Pause for:
- architecture or engine-boundary changes with material downstream impact;
- destructive operations or data-loss risk;
- scope expansion or changes to non-goals;
- changes to security, governance, permissions, or release policy;
- subjective design/game-feel decisions;
- any approval required by the project's existing workflow.

The loop never overrides existing safety hooks, approval gates, or project-specific quality standards.

## Bounded convergence

- Default cap: 8 meaningful iterations.
- After one failure, diagnose and change the hypothesis/action.
- After two materially different failed approaches to the same issue, stop BLOCKED unless new evidence supports another approach.
- Do not repeat unchanged prompts or commands hoping for a different result.
- Do not auto-commit, merge, push, reset, clean, or switch worktrees unless explicitly authorized.

## Relationship to Claude Code loop features

This project skill is the portable, project-governed workflow. It does not depend on a particular native `/goal` implementation or a Stop hook that reinjects the same prompt.

- Native goal-based execution may be used as an outer convenience only when the installed Claude Code version supports it and its behavior is understood.
- Time-based `/loop` is for recurring checks, not a single feature implementation.
- Ralph-style repeated-prompt loops are not the default: replaying a large unchanged prompt can increase context cost and does not replace state-based evaluation.
- Deterministic hooks may validate local conditions, but must not silently continue the mission or bypass a human approval.

## Mission-state template

```markdown
# Mission: <short title>

## Contract
- Goal:
- Acceptance criteria:
  - [ ] AC-1 — <observable check>
- Non-goals:
- Constraints:
- Approval gates:
- Iteration cap: 8

## Execution
- Status: CONTINUE | DONE | BLOCKED | NEEDS USER
- Iteration: 0
- Phase:
- Last observed Git state:
- Decisions:
- Decision required (when NEEDS USER):
- Decision rationale/options/consequences:
- Attempts tried:
- Current hypothesis:

## Evidence
| Criterion | Status | Evidence |
|---|---|---|
| AC-1 | NOT RUN | — |

## Blockers
- None

## Next action
- <one concrete action, including the exact action after a pending user decision>
```
