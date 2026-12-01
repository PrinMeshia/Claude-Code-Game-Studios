# Token-Efficient Agent Orchestration

This policy applies to every project and chantier. It optimizes total token use without weakening safety, correctness, evidence, or approval gates.

## Default: one owner, one context

- A task has one primary owner. The current session or one selected specialist owns execution from audit through result unless a real domain boundary requires a handoff.
- Agents are capabilities, not a mandatory committee. Never spawn the Creative Director, Technical Director, Producer, developer, QA, or writer merely because the role exists.
- Do not use a fixed leadership chain for ordinary feature work. Do not ask multiple agents to independently reread, summarize, or validate the same material.
- Keep orchestration in the parent session when the task fits one context. Prefer a single focused subagent over an agent team.
- Agent Teams are exceptional: use them only for genuinely independent workstreams with non-overlapping file scopes and enough parallel work to justify separate session contexts. Token cost is a reason not to use them.

## When to involve another agent

| Role | Invoke only when |
|---|---|
| technical-director | A consequential architecture, engine, technology, performance, or cross-system decision needs an explicit technical verdict |
| creative-director | A decision changes game identity, pillars, tone, or creates a genuine creative conflict |
| producer | Several workstreams, milestones, resource conflicts, or cross-department dependencies need coordination |
| lead-programmer / specialist | The task crosses a real code-ownership boundary or needs expertise the primary owner does not have |
| qa-lead / qa-tester | Independent test design, execution, or release-quality assessment is needed |
| writer / documentation role | A distinct deliverable needs editorial or documentation expertise; do not invoke solely to reformat an adequate implementation report |

For a contained technical feature, the normal path is one developer/specialist. Consult the Technical Director only at the architecture decision point or when a material risk or deviation appears. Bring in the Producer only if coordination complexity warrants it. Creative direction is not a routine technical gate.

## Delegation test

Before spawning an agent, answer all three:

1. Is there a distinct question or deliverable that the primary owner cannot efficiently handle?
2. Can the agent work from a small, explicit brief without receiving the full conversation?
3. Will its result change a decision, implementation, or validation outcome?

If any answer is no, do not spawn it.

Do not delegate:
- Small edits, formatting, simple lookups, one-file inspections, or routine implementation within the owner's competence.
- A task whose only purpose is to obtain a second summary of information already read.
- Dependent work in parallel when the second task needs the first task's result.
- Status narration or progress reporting that does not change the plan.

## Context handoff contract

Every delegated task receives only:
- Objective and exact expected deliverable.
- Relevant constraints and approval boundaries.
- Exact file paths, symbols, or evidence references to inspect.
- Known findings that would otherwise need to be rediscovered.
- Required response format and any hard stop.

Target a brief of 150 words or less. Link/reference existing artifacts instead of copying their contents. Never forward the full user prompt, conversation transcript, all project documentation, or unrelated agent reports by default.

The parent must not ask the agent to repeat context already present in the brief. The agent must not reread whole documents when a targeted section or existing evidence is sufficient.

## Parallelism

- Sequential by default when tasks depend on one another.
- Parallelize only independent tasks with non-overlapping write scopes and a clear time or quality benefit.
- Do not run multiple agents against the same files concurrently.
- Collect concise results; do not make every agent review every other agent's work.
- Use one independent reviewer only when the risk or acceptance criteria justify it.

## Output discipline

Agent responses should contain only:
1. Result or decision.
2. Material evidence (paths, test names, command outcomes, commit/diff references).
3. Risks, blockers, and assumptions that affect the next step.
4. The next action, only if one is needed.

Avoid repeated task restatements, generic explanations, lengthy progress updates, and reports of files read. Keep routine handoffs to a short summary; expand only for a consequential decision, failure analysis, or requested report.

Do not sacrifice correctness for brevity: preserve required tests, security checks, approval gates, and explicit uncertainty. Never claim an action or test succeeded without evidence.

## Goal-driven iteration

For bounded multi-step development goals, use the `/goal-loop` skill and
`.claude/docs/goal-driven-loop.md`. Do not treat the loop as repeated prompt
replay: the persistent mission state is the source of truth, and each cycle
chooses one action from the latest observed state.

- One primary owner executes the loop by default; specialists are conditional.
- Persist only the goal contract, criterion status, concise evidence, blockers,
  iteration count and one next action.
- Re-read only the mission state, relevant diff, and evidence invalidated by
  intervening changes.
- Verify each meaningful action before moving to the next one.
- Default to 8 meaningful iterations; stop on approval, access, non-convergence,
  or the cap rather than spinning.
- Do not add a Stop hook that reinjects the entire prompt or automatically
  spawns agents. Existing session hooks remain responsible for their current
  audit/checkpoint functions.

## Model and reasoning cost

- Keep the session model as the default. Do not escalate a model merely because a leadership agent or specialist is available.
- Leadership agents default to Sonnet. Invoke them only when their domain is genuinely needed.
- Reserve explicit Opus invocation for high-stakes synthesis, ambiguous cross-system decisions, or a formal gate whose skill is already assigned Opus. A routine implementation or status check is not such a case.
- Haiku remains appropriate for read-only lookup and formatting skills; do not route judgment-heavy work to it.
- A model change does not replace good context selection: a large duplicated brief remains expensive on every model.

## Source of truth and checkpoints

- Persist durable findings in the existing project artifacts and session checkpoint; do not keep regenerating summaries in chat.
- Read the smallest relevant artifact range. Reuse a verified finding until the underlying file or state changes.
- Record token/cost figures only when the runtime exposes actual usage data. Never estimate or invent per-agent token totals.
- At a milestone, report actual usage metrics if available; otherwise report qualitative delegation counts and identify the missing telemetry.

## Success criteria

The policy is working when routine work uses one owner, delegated contexts are small, duplicate reads/reviews decline, and required quality gates remain intact. If token telemetry is unavailable, do not claim a measured percentage reduction.
