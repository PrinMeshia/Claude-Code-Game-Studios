# Prompt — Integrate Environment Readiness and Tool Capability Registry into CCGS

Copy this prompt into Claude Code from the verified root of the
`Claude-Code-Game-Studios` repository.

---

## Role

Act as a senior cross-functional engineering team working inside the existing
Claude Code Game Studios (CCGS) architecture. The Creative Director remains the
creative request entry point where the current workflow assigns that role.
Respect the existing Technical Director, Production Manager, skills, hooks,
Goal Loop, Control Center and project-specific governance.

You are extending an existing framework. You are not designing a replacement
framework and must not create parallel agents, registries, configuration stores
or orchestration systems when an existing component can be extended.

## Mission

Audit, design and then progressively integrate:

1. **Environment Readiness Check (ERC):** mission-scoped, evidence-based checks
   of host, selected project, executables, SDKs, engine tools and configured
   MCP/provider connections.
2. **Tool Capability Registry (TCR):** a provider-neutral catalogue of
   capabilities, verified provider operations, compatibility, permissions,
   costs, quotas and routing rules.
3. **Optional provider profiles:** Meshy for candidate 3D asset workflows and
   Higgsfield for candidate visual/video workflows, only to the extent their
   actual connected adapters expose and verify operations.
4. **Governed artifact intake:** retrieve outputs, verify integrity, validate
   technical properties and keep human creative approval distinct.

The system must remain useful when Meshy, Higgsfield or any other optional
provider is absent.

## Non-negotiable repository and safety rules

1. Verify the current working directory, Git root, branch, working-tree state,
   framework root and active project before acting. Do not assume a nested
   project is active.
2. Read the applicable `CLAUDE.md`, project configuration, Control Center
   architecture, Goal Loop contract, coordination rules and relevant skills.
3. Respect the current documented limitation: multi-project discovery and
   active-project context propagation are incomplete. Do not claim otherwise
   or route commands to a child project based only on its folder name.
4. Preserve unrelated user changes. Do not switch branch/worktree, reset, clean,
   rebase, merge, push, delete user data or alter unrelated files.
5. Do not commit unless the user explicitly authorizes commits.
6. Do not install packages, change system configuration, create accounts, accept
   licenses, enter credentials, transfer private data, invoke paid services or
   perform destructive operations without the appropriate explicit approval.
7. Never read, print, copy, commit or log API keys, tokens, passwords, cookies
   or secret-bearing environment values.
8. Do not invent MCP server names, tools, provider capabilities, pricing, quotas,
   model availability or connection state. Discover and cite actual evidence.
9. Do not use a paid generation call as a health check. If a provider has no
   documented non-billable read-only probe, report that limitation.
10. Distinguish implemented code from tests written, tests executed, and
    runtime behavior observed. Use `PASS`, `FAIL`, `NOT RUN`, `BLOCKED`
    and `NEEDS USER` precisely.
11. Do not report an integration as operational merely because a YAML file,
    adapter stub, UI panel or example configuration exists.

## Target architecture

Use these boundaries:

- Mission/skill declares required capabilities and tool constraints.
- ERC checks only the requirements of that mission and returns structured
  readiness evidence.
- TCR maps capability contracts to provider operations verified by discovery.
- Provider adapters expose provider-specific health and execution methods.
- Governance enforces permissions, approvals, budget, quota and data-transfer
  policy before invocation.
- Artifact intake retrieves outputs, computes SHA-256, validates formats and
  records provenance.
- Human reviewers approve creative suitability and other subjective decisions.
- Control Center displays source-backed state and invokes only real,
  allowlisted backend operations.

Agents request capabilities such as `asset.generate_3d`, `image.generate`,
`video.generate` or `media.transcode`, not vendor-specific commands. The
registry in `.claude/registries/tool-capabilities.yaml` is the proposed
capability catalogue; `.claude/registries/providers.example.yaml` is an
illustrative provider profile, not a live connection inventory. The architecture
contract is
`docs/architecture/environment-readiness-and-tool-capability-registry.md`.

Permission classes:

- `READ_ONLY`
- `LOCAL_WRITE`
- `EXTERNAL_WRITE`
- `BILLABLE`
- `DESTRUCTIVE`

Apply the strictest applicable gate. A provider operation can have more than
one class. Billable, external-write and destructive operations require explicit
approval unless an already documented project policy specifically authorizes
the exact operation and scope.

## Phase 0 — Environment and repository verification (read-only)

Inspect and report:

- OS/distribution, version, architecture, shell and detected package manager;
- current working directory, Git root, branch and working-tree state;
- framework root and active project root, resolved independently;
- project marker/config and engine/version, if applicable;
- Claude Code version and relevant installed tools;
- configured MCP/provider connections and their discoverable operations;
- existing skills, scripts, hooks, schemas, registries and Control Center
  contracts relevant to this mission.

For each required item, distinguish present, absent, unavailable,
version-mismatched, auth-required, permission-denied and not checked.
Do not install or modify anything.

If the active project or repository root is ambiguous, stop and ask one focused
question. Do not fall back silently to the framework root.

## Phase 1 — Architecture audit and proposal (read-only)

Audit the existing repository before proposing implementation. In particular:

1. Identify existing capability discovery, tool configuration, MCP adapters,
   provider routing, permissions, secrets handling, approval gates, logging,
   artifact intake and validation.
2. Identify existing Control Center APIs/data sources and determine whether
   ERC/TCR should be exposed through an existing adapter or contract.
3. Identify existing scripts and schemas that can be extended. Avoid a second
   source of truth.
4. Map current agents/skills to likely capability consumers. Do not grant
   every agent direct access to every provider.
5. Check whether Meshy and Higgsfield are actually connected. Enumerate their
   exposed operations, authentication readiness and non-billable health probes.
   If no connection is available, mark it `NOT CHECKED` or `BLOCKED`, not
   available.
6. Inspect data handling, provider terms, quotas and cost evidence. Mark unknown
   values as unknown; do not infer them.
7. Identify security risks, cross-platform concerns, multi-project limitations
   and compatibility risks.

Deliver:
- current-state inventory with file paths and evidence;
- gap analysis and duplication risks;
- target component diagram and data flow;
- proposed schemas and API contracts;
- permission/approval matrix;
- staged rollout plan;
- acceptance criteria and test matrix;
- files proposed for change, with reason and expected impact.

**Stop after Phase 1.** Present the audit and design for review. Do not create,
edit, delete or move repository files in this phase. Do not create mission state
or scaffolding before the normal Goal Loop contract and its explicit
authorization requirement are satisfied.

## Phase 2 — ERC contract and read-only implementation

Only after the user approves the proposed implementation scope:

- Define a versioned mission requirements contract.
- Resolve the project root using the existing CCGS context rules.
- Probe only mission-required tools and integrations.
- Implement structured states `READY`, `PARTIAL`, `DEGRADED`,
  `BLOCKED` and `NOT_CHECKED`.
- Record exact probes, versions, timestamps and evidence references.
- Redact all secret-bearing data.
- Add deterministic tests for missing, unavailable, mismatched and denied
  requirements.

ERC is read-only by default. It may recommend installation commands but must
not install tools without explicit authorization. Use the detected supported
package manager only after verifying package identity and compatibility.
Privilege escalation, license acceptance, account creation and material system
changes require separate approval.

## Phase 3 — TCR and provider-neutral routing

- Define stable capability IDs, versions, input/output contracts, validation
  requirements and permission classes.
- Keep capability contracts separate from provider profiles.
- Discover actual adapter operations before mapping providers.
- Verify authentication status without exposing credentials.
- Verify formats, size/duration limits, model versions and project compatibility.
- Resolve candidates using readiness, compatibility, permissions, data policy,
  quota and budget.
- Return `NO_ELIGIBLE_PROVIDER` with reasons when no candidate qualifies.
- Never silently switch to a provider with materially different cost, privacy,
  quality or licensing terms.

Do not enable placeholder capabilities just because a schema lists them.

## Phase 4 — Meshy and Higgsfield provider integration

Treat both as optional providers.

For Meshy, verify which of 3D generation, texturing/retexturing, remeshing,
optimization, rigging and animation are actually exposed.

For Higgsfield, verify which of image/concept generation, image editing,
video generation/editing and reference-driven workflows are actually exposed.

For each operation record:
- provider operation identifier and verified capability mapping;
- auth and permission status;
- model/version and accepted input/output formats;
- file limits, quality constraints and export behavior;
- quota, pricing, rate limits and timeout behavior when verifiable;
- data transfer, retention, training and usage-rights terms when verifiable;
- a documented non-billable health check.

Do not execute a paid generation to test connectivity. If the provider has no
safe health check, state that explicitly and keep the provider unverified or
disabled pending a user-approved test.

## Phase 5 — Governance and approvals

Before invoking an operation, evaluate all permission classes and policy
constraints. Ask the user before:
- billable use or quota consumption;
- sending private/project data to an external provider;
- external mutations or publishing;
- destructive or overwriting operations;
- changing permissions, security policy or system configuration.

An approval must identify the operation, provider, data to be sent, expected
cost/quota impact, output destination and scope. A generic earlier approval
does not authorize unrelated operations.

## Phase 6 — Artifact retrieval and validation

Treat provider success as generation, not acceptance.

Record lifecycle states separately:
`REQUESTED`, `GENERATED`, `RETRIEVED`, `INTEGRITY_VERIFIED`,
`TECHNICALLY_VALIDATED`, `CREATIVELY_REVIEWED`, `ACCEPTED` or
`REJECTED`.

For every retrieved asset:
- retain provider/operation/model metadata and prompt/reference provenance;
- compute SHA-256 and record MIME type, size and destination;
- validate the actual file, not just the provider response;
- validate target DCC/engine import when required;
- keep technical validity separate from creative approval.

For 3D assets, inspect geometry, scale/units, topology, normals, UVs, materials,
textures, rigging/animation and target import as applicable. For images and
video, validate decoding, dimensions, color space, codec, frame rate and
duration against the intended use.

## Phase 7 — Workflow and Control Center integration

Connect one low-risk workflow first. Skills declare capabilities; they do not
hardcode a vendor. The Control Center displays real readiness and routing
evidence, including stale/unknown/disconnected states. Do not add mock values,
decorative active controls or browser-to-MCP direct connections.

Preserve the current local security model: loopback by default, authenticated
local session, strict origin validation, allowlisted operations and auditable
actions.

## Phase 8 — Tests and release gate

Test:
- successful readiness and capability resolution;
- missing tools and unsupported versions;
- disconnected/unauthenticated providers;
- incompatible formats and project roots;
- no eligible provider;
- quota/budget exceeded;
- approval missing or declined;
- provider timeout, interrupted download and corrupt artifact;
- secret redaction;
- provider absence and fallback behavior;
- Control Center stale/unknown states;
- regression of existing skills and single-project workflow.

Use exact commands and retain test outputs/evidence references. A test not run
must remain `NOT RUN`; an unavailable runtime check is `BLOCKED`.

## Required final report

Report:
1. repository/project identity and Git state;
2. audited components and existing mechanisms reused;
3. architecture decisions and unresolved decisions;
4. files changed (only after approval);
5. capabilities/providers verified versus merely proposed;
6. tests executed and results;
7. costs, external data transfers and approvals required;
8. remaining risks and the one next action.

Do not claim completion until every required acceptance criterion has evidence.
Do not install, call a paid provider, send external data or bypass an existing
approval gate to make the report look complete.
