---
name: goal-loop
description: "Executes a bounded, verifiable development goal through observe-act-verify iterations, persisting compact mission state. Use when the user asks you to carry a task through to completion rather than produce a plan or one-shot answer."
argument-hint: "[goal or existing mission-state path]"
user-invocable: true
disable-model-invocation: true
allowed-tools: Read, Glob, Grep, Write, Edit, Bash, AskUserQuestion
model: sonnet
---

# Goal-Driven Development Loop

## Purpose

Carry one bounded development goal from the current repository state to evidence-backed completion. This is a state-driven execution loop, not a repeated prompt and not a mandatory multi-agent workflow.

The loop owns implementation only within the user's approved scope. It must not replace existing project-specific workflows, quality gates, engine validation, approval rules, or safety hooks. When a dedicated workflow already owns the requested operation (for example `/dev-story`, `/story-done`, or `/prototype`), use that workflow for its phase; the loop may coordinate the larger goal but must not duplicate or bypass the workflow's gates.

## Start: establish the goal contract

1. Resolve the active project root. Confirm the current working directory is the intended Git checkout; do not switch to a worktree. If the launcher or environment indicates a different root, stop and explain.
2. Inspect only the minimum context needed: `git status --short --branch`, recent relevant commits, the named task artifacts, and the directly relevant source/config files. Do not reread the entire repository or conversation.
3. If the user supplied a concrete goal, translate it into a compact contract. If a critical outcome, scope boundary, or acceptance criterion is missing, ask one focused question before implementation.
4. Define:
   - **Goal**: one observable outcome.
   - **Acceptance criteria**: binary or evidence-backed checks.
   - **Non-goals**: adjacent work explicitly excluded.
   - **Constraints**: architecture, engine/version, paths, compatibility, direct-checkout policy.
   - **Approval gates**: irreversible/destructive actions, material architecture changes, scope expansion, subjective decisions.
   - **Iteration cap**: default 8 meaningful iterations; lower for small tasks. Never silently raise it.
   - **Stop conditions**: approval required, missing capability, repeated failure, budget/time limit, or acceptance criteria met.
5. **Present the complete mission contract to the user before creating any mission-state file.** Show the goal, acceptance criteria, non-goals, constraints, approval gates, iteration cap and stop conditions. Then ask this exact question, substituting the resolved slug:

   `May I write .claude/state/goals/<slug>/mission-state.md?`

   Wait for an explicit affirmative answer. Do not create the directory or file before that authorization. If authorization is declined or unclear, do not write; provide the contract and stop in a read-only state.
6. After authorization, persist the contract at `.claude/state/goals/<slug>/mission-state.md`. If the user supplied an existing state path, resume it instead of creating a duplicate; do not ask permission to create a file that already exists. Updates to existing state and creation of any other files remain subject to the repository's normal authorization rules.

Use `.claude/docs/goal-driven-loop.md` as the state schema and operating contract. Do not copy the whole user request into the state file.

## Each iteration

Repeat the following cycle until a stop condition:

### 1. Observe

Read the mission state, current Git status/diff, and only the evidence or files relevant to the next unmet criterion. Re-check the active project root if the execution context may have changed.

### 2. Decide

Choose the single smallest useful action that advances the highest-priority unmet criterion. Prefer a deterministic check or a narrow implementation step. Do not regenerate the full plan on every iteration.

Before delegating, apply the three-question delegation test in `.claude/docs/token-efficient-orchestration.md`. One primary owner is the default. Do not spawn a director/producer/developer/QA chain. Parallel work is allowed only for independent scopes with non-overlapping writes and a clear benefit.

### 3. Act

Make the change in the active checkout. Preserve unrelated user changes. Do not reset, clean, overwrite, rebase, merge, push, or delete user work unless explicitly authorized. Follow the repository's existing conventions and project-specific skills.

If a material architecture choice, destructive operation, scope expansion, or other approval-gated decision appears, stop and ask. Guided autonomy permits routine reversible work; it does not authorize strategic decisions.

### 4. Verify

Run the narrowest meaningful verification immediately after the action. Prefer deterministic tests, linters, static checks, and builds before broader integration checks. For engine work, use the actual target engine/tooling and distinguish compile success from runtime/editor/gameplay validation.

Never treat an attempted command as passing evidence. Record exact commands, outcomes, and unavailable checks. Do not claim editor/MCP/runtime validation unless it actually ran and returned evidence.

### 5. Evaluate and checkpoint

Compare evidence against acceptance criteria. Classify each criterion as:
- `PASS` — verified with evidence;
- `FAIL` — checked and failed;
- `NOT RUN` — not executed;
- `BLOCKED` — cannot be checked with current access/capability;
- `NEEDS USER` — requires human judgment or approval.

Update `mission-state.md` after every meaningful iteration: current phase, criterion statuses, concise evidence, decisions, blockers, iteration count, current hypothesis, attempts tried, and exactly one next action. Keep it compact; do not append transcripts or full command output.

**Before pausing for any user decision or approval**, first checkpoint the mission state with `Status: NEEDS USER`, the exact decision required, why it is needed, relevant options and consequences, work already completed, affected criterion status, and the precise next action to take after the answer. Then present the decision to the user. Never stop at an approval gate with the decision or next step existing only in conversational context.

### 6. Choose the next state

- **CONTINUE** only when a specific next action can advance an unmet criterion.
- **DONE** only when every required criterion is PASS and the required quality gates have evidence.
- **BLOCKED** when progress depends on unavailable access, a missing dependency, repeated non-converging failure, or a hard limit.
- **NEEDS USER** when approval or subjective evaluation is required.

Do not loop on the same failed action. After one failed attempt, diagnose and change the approach; after two materially different failed approaches to the same issue, stop as BLOCKED unless new evidence justifies another attempt.

## Completion and handoff

At the end, provide a concise report:
1. Outcome: DONE / BLOCKED / NEEDS USER.
2. Acceptance criteria: PASS / FAIL / NOT RUN / BLOCKED with evidence.
3. Changed files and relevant commit/diff state.
4. Tests and checks actually executed.
5. Remaining risks or decisions.
6. One next action, only if needed.

Do not commit automatically unless the user or the existing project workflow explicitly authorized it. Do not say "complete" when any required criterion is merely NOT RUN or BLOCKED.

## Resume

When the user says continue/resume, read the existing mission state first, then verify that the recorded Git/evidence state still matches reality. Reuse valid findings; re-check only evidence invalidated by changes. Continue from the recorded next action, not from the original full prompt.

## Hard stops

Stop immediately for:
- missing user approval at an approval gate (persist `NEEDS USER` and the exact decision/next action before pausing, whenever mission-state creation has already been authorized);
- no explicit authorization to create a new mission-state file;
- destructive or potentially data-losing operation outside the explicit scope;
- wrong or ambiguous project checkout;
- required engine/editor/MCP/runtime capability unavailable;
- acceptance criteria that cannot be made observable without user judgment;
- iteration cap reached;
- repeated failure without a new hypothesis.

A hard stop is a valid result. Never fabricate progress to satisfy the loop.
