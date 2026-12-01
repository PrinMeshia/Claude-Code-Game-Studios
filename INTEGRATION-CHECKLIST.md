# ERC / TCR Integration Checklist

This checklist tracks the staged integration defined in
[the architecture contract](docs/architecture/environment-readiness-and-tool-capability-registry.md).
It is not evidence that any item is already implemented.

## Phase 0 — Environment and repository audit

- [ ] Confirm working directory, Git root, branch and working-tree state.
- [ ] Confirm framework root and selected project root independently.
- [ ] Read the applicable `CLAUDE.md`, `project.yaml`, Control Center architecture and relevant workflow contracts.
- [ ] Inventory existing tool/MCP discovery, provider configuration, permissions, hooks and secret handling.
- [ ] Identify overlaps with existing scripts and avoid duplicate registries/services.
- [ ] Record host OS, shell and package manager without changing the host.
- [ ] Produce a gap analysis and proposed architecture. No implementation in this phase.

## Phase 1 — ERC contract and read-only implementation

- [ ] Define a versioned mission requirements schema.
- [ ] Resolve project identity using the existing CCGS project-context contract.
- [ ] Probe only mission-required executables, versions and integrations.
- [ ] Implement `READY`, `PARTIAL`, `DEGRADED`, `BLOCKED`, `NOT_CHECKED`.
- [ ] Distinguish absent, unavailable, version mismatch, auth required and permission denied.
- [ ] Ensure reports never contain secrets.
- [ ] Test absent tools, malformed versions, unavailable probes and wrong project roots.
- [ ] Keep installation suggestions read-only; do not install dependencies.

## Phase 2 — TCR schema and resolver

- [ ] Validate `.claude/registries/tool-capabilities.yaml` against a formal schema.
- [ ] Validate provider declarations separately from capability contracts.
- [ ] Match provider operations only when discovered and verified.
- [ ] Enforce input/output formats, project compatibility and permission classes.
- [ ] Return deterministic `NO_ELIGIBLE_PROVIDER` when no candidate qualifies.
- [ ] Test unavailable, unauthenticated, incompatible and over-budget providers.
- [ ] Verify provider absence does not break unrelated workflows.

## Phase 3 — Meshy and Higgsfield discovery

- [ ] Inspect configured MCP connections and enumerate their actual exposed tools.
- [ ] Confirm authentication state without reading or logging credential values.
- [ ] Map only operations confirmed by discovery.
- [ ] Verify supported models, versions, input/output formats and limits.
- [ ] Verify quotas, pricing and rate limits from authoritative provider data.
- [ ] Verify data-transfer, retention and usage-rights terms.
- [ ] Identify a non-billable, read-only health check for each provider.
- [ ] Keep each provider disabled until its profile is verified and approved.
- [ ] Do not generate paid test assets during health checks.

## Phase 4 — Governance and artifact intake

- [ ] Enforce `READ_ONLY`, `LOCAL_WRITE`, `EXTERNAL_WRITE`, `BILLABLE`, `DESTRUCTIVE`.
- [ ] Require explicit approval for billable and external operations unless an explicit policy already authorizes them.
- [ ] Record approval reference, mission, provider, capability and budget.
- [ ] Retrieve outputs to a controlled staging location.
- [ ] Compute SHA-256 and record source metadata.
- [ ] Run format-specific technical validation.
- [ ] Keep technical validation separate from creative approval.
- [ ] Test provider failures, interrupted retrieval and corrupted output.

## Phase 5 — Workflow and Control Center integration

- [ ] Let workflows declare capability requirements without naming vendors.
- [ ] Route requests through the TCR and governance layer.
- [ ] Expose source-backed readiness/provider status to the Control Center.
- [ ] Show stale, unknown and disconnected states explicitly.
- [ ] Ensure UI actions call a real authorized backend operation; no decorative active controls.
- [ ] Preserve current multi-project runtime limitations and single-project compatibility.

## Phase 6 — Validation and rollout

- [ ] Add positive and negative contract tests.
- [ ] Add cross-platform tests for supported OS/shell combinations.
- [ ] Verify secret redaction in logs, reports and error paths.
- [ ] Verify no provider call occurs before required approval.
- [ ] Verify no hidden install, external write, billable call or destructive operation occurs.
- [ ] Run existing framework tests and relevant skill tests.
- [ ] Record exact commands, results and evidence references.
- [ ] Roll out one low-risk workflow first; do not enable all capabilities at once.


## Phase 7 — Source-control provider abstraction (GitHub / GitLab)

- [ ] Keep local Git operations separate from forge API operations.
- [ ] Define provider-neutral SCM capability contracts.
- [ ] Define project-level provider selection without changing the root framework `project.yaml`.
- [ ] Define secret-free provider instance configuration and secret references.
- [ ] Support GitLab.com and GitLab Self-Managed through one GitLab adapter.
- [ ] Support configurable GitLab base URLs, API v4 roots and relative URL paths.
- [ ] Verify nested group/project paths and remote-to-project identity matching.
- [ ] Inspect existing GitHub operations and map them to the normalized contract.
- [ ] Probe authentication and permissions independently from Git transport.
- [ ] Add distinct outcomes for auth, permission, unsupported capability, version mismatch, rate limit and instance/network errors.
- [ ] Keep Git LFS readiness separate from forge API readiness.
- [ ] Add GitHub and GitLab fixture tests, including a Self-Managed compatibility target.
- [ ] Prove the selected project's provider is used instead of the framework repository's provider.
- [ ] Keep all remote writes disabled until capability-specific approval gates pass.
- [ ] Verify backward compatibility for existing GitHub-only projects.

## Release gate

ERC/TCR is not operational until the architecture's acceptance criteria pass with
evidence. A committed schema, a connected MCP indicator or a generated artifact
alone is not sufficient proof.
