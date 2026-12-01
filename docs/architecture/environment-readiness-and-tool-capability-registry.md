# Environment Readiness Check and Tool Capability Registry

**Status:** Architecture proposal for staged integration  
**Scope:** Framework-level capability discovery, readiness reporting, provider routing and governance  
**Compatibility:** Existing single-project workflow remains authoritative. This design does not claim that multi-project runtime or provider adapters are already implemented.

## 1. Goals

Introduce two complementary framework services:

- **Environment Readiness Check (ERC):** determine whether the current host, project and required tools are ready for a specific mission.
- **Tool Capability Registry (TCR):** describe capabilities independently of vendors, map providers to those capabilities, and route requests only to providers that are available, authorized and compatible.

The system must work when optional providers such as Meshy or Higgsfield are absent. Provider absence must reduce available capabilities, not make the framework unusable.

## 2. Architectural boundaries

ERC and TCR are framework services, not new autonomous agents and not replacements for existing skills, hooks, project configuration or engine integrations.

Responsibilities:

| Component | Responsibility |
|---|---|
| Mission / skill | Declares the capabilities and tools it requires |
| ERC | Inspects host, project, executable tools and MCP/provider readiness |
| TCR | Resolves capability definitions, provider compatibility and policy |
| Provider adapter | Performs provider-specific health checks and operations |
| Governance layer | Enforces permission, approval, budget and data-transfer policy |
| Artifact intake | Retrieves, hashes, classifies and validates returned artifacts |
| Human reviewer | Makes creative approval and other explicitly human decisions |

The Control Center may display ERC/TCR results, but it is a consumer of their contracts. It must not create a parallel source of truth.

## 3. Environment Readiness Check

### 3.1 Scope the check to the mission

A readiness check must be requirement-driven. Do not scan or install every conceivable tool for every task.

A mission declares requirements such as:

- required executables and minimum versions;
- required SDKs, runtimes, engines or project-specific tools;
- required MCP/provider capabilities;
- required authentication state (never credential values);
- required permissions and filesystem access;
- expected input/output formats;
- whether a check must be non-billable.

The check resolves the actual project root and working directory before inspecting project files. It must respect the current repository's single-project behavior and the documented incomplete multi-project runtime. Never infer that a child directory is the active project merely because it exists.

### 3.2 Inspection phases

1. **Host identification:** OS, distribution/version, architecture, shell, package manager and relevant environment facts.
2. **Project identity:** current working directory, Git root, branch, working-tree state, project marker/config, engine and pinned version when configured.
3. **Executable inventory:** presence, version and functional probe for each mission-required executable.
4. **MCP/provider discovery:** configured provider, connection state, exposed operations, authentication readiness, permissions and health-check result.
5. **Compatibility:** verify required versions, formats, project constraints and adapter support.
6. **Policy evaluation:** classify required actions as read-only, local write, external write, billable or destructive; identify approvals needed.
7. **Readiness report:** emit a structured result and concise human-readable summary.

### 3.3 Status vocabulary

| Status | Meaning |
|---|---|
| `READY` | All mandatory requirements are verified and usable |
| `PARTIAL` | Some optional capabilities are unavailable; mandatory requirements pass |
| `DEGRADED` | A required capability is present but impaired or below a non-fatal threshold |
| `BLOCKED` | A mandatory requirement or approval is missing |
| `NOT_CHECKED` | No valid check was run; never interpret as ready |

Each requirement also records an observation state: `PRESENT`, `ABSENT`, `VERSION_MISMATCH`, `UNAVAILABLE`, `AUTH_REQUIRED`, `PERMISSION_DENIED`, `INCOMPATIBLE`, or `NOT_CHECKED`.

A status is a conclusion over recorded observations, not a free-form agent assertion. Preserve the exact probe, timestamp, source and outcome.

### 3.4 Installation policy

ERC is read-only by default. It may recommend installation commands, but must not silently mutate the host.

Installation may proceed only when:
- the user has explicitly authorized the installation scope or a pre-existing project policy clearly grants it;
- the package manager and package identity are verified;
- the install does not require privilege escalation, account creation, license acceptance, secret entry or a material system-wide change without separate approval;
- the installed version is compatible with the project;
- the post-install functional probe is run and recorded.

Never assume Homebrew. Select only a package manager detected on the current host (for example Homebrew, DNF, APT or Winget) and follow project policy. Never pipe an unreviewed remote script directly into a shell.

### 3.5 Example report

The following is illustrative schema, not a report of the current machine:

```yaml
schema_version: 1
check_id: erc-example
checked_at: "2026-01-01T12:00:00Z"
scope:
  project_root: "<resolved absolute path>"
  mission_id: "<mission identifier>"
  required_capabilities: [asset.generate_3d]
status: PARTIAL
requirements:
  - id: git
    kind: executable
    state: PRESENT
    version: "<observed version>"
    evidence: "<probe reference>"
  - id: meshy.generate_3d
    kind: provider_capability
    state: AUTH_REQUIRED
    evidence: "<redacted provider health result>"
approvals_required: []
```

Never store tokens, API keys, passwords, cookies or secret-bearing environment values in reports or logs.

### 3.6 ERC v1 — implemented contract

The first implementation is deliberately read-only and limited to mission requirements
that can be verified without a provider adapter.

A mission contract is JSON, described by
**.claude/schemas/erc-mission-requirements.schema.json** and checked by the
matching Python standard-library validator in the executable. No JSON Schema
runtime dependency is introduced. The executable entry point is:

~~~bash
python .claude/scripts/environment-readiness.py \
  --requirements <path-to-mission-requirements.json> [--project <project-id-or-path>]
~~~

~~~json
{
  "schema_version": 1,
  "mission_id": "covlab-preflight",
  "project": {
    "selector": "covLab"
  },
  "requirements": [
    {
      "id": "git",
      "kind": "executable",
      "name": "git",
      "mandatory": true,
      "min_version": "1.0"
    },
    {
      "id": "asset-generation",
      "kind": "provider_capability",
      "capability_id": "asset.generate_3d",
      "mandatory": false
    }
  ]
}
~~~

The optional CLI **--project** selector takes precedence over **project.selector** in the
mission contract. When neither is supplied, the existing **project-context.sh**
selection rules apply; an ambiguous or invalid selection blocks the report. The
resolver's framework root must match the framework containing the ERC script.

Supported requirement kinds:

- **executable**: the contract supplies an executable *basename*, never a path or
  shell command. ERC resolves it through **PATH** and runs only the fixed
  [executable, "--version"] argument vector, without a shell, with a five-second
  timeout. Raw stdout/stderr is not retained in the report. Child processes receive only
an explicit non-secret environment allowlist; arbitrary user variables are
not forwarded. A numeric version is
  compared component-by-component against **min_version** and
  **recommended_version**.
- **provider_capability**: records the capability ID but returns **NOT_CHECKED**.
  ERC v1 has no verified MCP/provider discovery adapter. It does not infer a
  provider, test credentials, connect to a service or invoke a provider.

The host snapshot records OS, release, Linux distribution when available,
architecture, shell, Python version and detected package-manager executable names.
Package managers are detected through PATH only; no package-manager command is
run. The project snapshot reuses **project-context.sh** and **yaml-helper.sh**, verifies
that the selected project is its own Git root, and records the branch, HEAD commit,
worktree cleanliness and configured engine name/version when available.

Overall status is calculated mechanically in this order:

1. **BLOCKED** when project identity/Git verification fails or any mandatory
   requirement is not **PRESENT**.
2. **DEGRADED** when mandatory requirements meet their minimum versions but miss
   a declared recommended version.
3. **PARTIAL** when only optional requirements are absent, unavailable, below
   recommendation or **NOT_CHECKED**.
4. **READY** when project verification succeeds and every declared requirement
   is satisfied.

**VERSION_MISMATCH** means the executable version is below **min_version**;
**UNAVAILABLE** means the executable exists but the fixed version probe failed,
timed out or yielded no parseable numeric version; **ABSENT** means it was not
found through PATH. A version below the recommendation remains **PRESENT**,
with **recommended_version_met: false**, so the overall status can be
**DEGRADED** or **PARTIAL** without misclassifying the executable as missing.

The command emits one JSON report containing the mission ID, check ID and
timestamp, framework/project identity, host snapshot, Git and engine evidence,
per-requirement observations, and an empty **approvals_required** list because
ERC v1 performs no write, external or billable action. It never writes a report
file by itself. Exit codes are **0** for **READY/PARTIAL**, **1** for **DEGRADED**,
**2** for **BLOCKED**, and **3** for an invalid mission contract (no readiness
report is emitted in that case).

This increment does **not** make the TCR operational. It does not load or
interpret **.claude/registries/tool-capabilities.yaml**, provider example files,
or provider credentials; it does not install dependencies, call the network,
inspect arbitrary environment variables, or change the Control Center UI.
**NOT_CHECKED** must never be treated as available.

## 4. Tool Capability Registry

### 4.1 Capability-first model

Agents request a capability, not a vendor or an MCP tool name. Examples:

- `image.generate`
- `image.edit`
- `video.generate`
- `video.edit`
- `asset.generate_3d`
- `asset.retexture`
- `asset.remesh`
- `asset.rig`
- `asset.animate`
- `media.transcode`
- `dcc.scene.inspect`
- `engine.asset.import`

These identifiers are illustrative starting points. Keep the registry minimal and add a capability only when a real workflow needs it.

Each capability definition records:
- stable ID and version;
- purpose and non-goals;
- accepted input/output MIME types and size constraints;
- quality/technical validation requirements;
- risk class and default permission;
- whether external data transfer can occur;
- whether the operation can incur cost;
- whether human creative approval is required.

### 4.2 Provider declarations

A provider declaration records:
- stable provider ID and display name;
- adapter type and configured endpoint/connection reference (never credentials);
- discovered operations and their verified capability mappings;
- authentication state, permissions and account/tenant context where safe;
- supported formats, limits, regions and model/version information;
- pricing/quota information only when it is available from a trustworthy source;
- rate limits, timeout behavior and data retention/training terms when known;
- health-check method and last observed result;
- availability and policy constraints.

Do not assume that a product has an MCP server, that a server is connected, or that a specific operation exists. Discover the actual tools exposed by the configured adapter and map only verified operations.

### 4.3 Routing

For a requested capability, the resolver:

1. loads the capability contract;
2. filters providers by verified operation support;
3. filters by readiness, authentication, permissions, format and project compatibility;
4. applies data-transfer, budget, quota and region policy;
5. ranks remaining eligible providers using configured preference and quality constraints;
6. returns the selected provider and a reasoned decision, or `NO_ELIGIBLE_PROVIDER`.

Do not silently substitute a provider with materially different terms, quality, data handling or cost. If several providers remain and the choice affects cost, privacy, output quality or creative direction, request a decision.

### 4.4 Permission classes

| Class | Meaning | Default |
|---|---|---|
| `READ_ONLY` | Inspect local/provider state without mutation | May run within mission scope |
| `LOCAL_WRITE` | Create or modify local files | Existing project write approval rules apply |
| `EXTERNAL_WRITE` | Send data or mutate a remote service | Explicit approval unless policy specifically authorizes it |
| `BILLABLE` | May consume credits, quota or paid usage | Explicit approval for the operation and budget |
| `DESTRUCTIVE` | Delete, overwrite, publish, release or irreversibly mutate | Explicit approval, exact target and impact |

An operation may have multiple classes (for example `[EXTERNAL_WRITE, BILLABLE]`). The strictest applicable gate wins. Health checks must be non-billable and non-mutating; if a provider offers no such probe, report that limitation rather than generating a paid test asset.

## 5. Meshy and Higgsfield provider profiles

Meshy and Higgsfield are optional provider integrations, not hard dependencies.

### Meshy — candidate 3D asset provider

Potential capabilities to verify against the connected service:
- 3D asset generation;
- texturing or retexturing;
- remeshing/optimization;
- rigging and animation, if exposed by the account/API.

Do not advertise any operation as available until the live adapter exposes it and the profile passes a health check. Record accepted prompts/references, supported export formats, model/version, geometry/texture constraints, quotas, pricing and rights/retention terms where documented.

### Higgsfield — candidate visual and video provider

Potential capabilities to verify:
- image/concept generation and editing;
- video generation/editing;
- reference-driven visual development and other media operations only if exposed.

Verify model availability, image/video formats, dimensions, duration, input/reference limits, watermark/export restrictions, quota/pricing, data handling and usage rights. Do not infer that a visual generation model can produce a production-ready game asset.

### Provider independence

A mission must remain operable when either provider is disconnected, unauthenticated, out of quota or unsupported. The router should select another eligible provider only when policy and output requirements allow it; otherwise it returns a precise blocker and a manual/alternative path.

## 6. Artifact intake and validation

A successful provider response is not an accepted production asset.

Use distinct lifecycle states:

- `REQUESTED`
- `GENERATED`
- `RETRIEVED`
- `INTEGRITY_VERIFIED`
- `TECHNICALLY_VALIDATED`
- `CREATIVELY_REVIEWED`
- `ACCEPTED`
- `REJECTED`

For each artifact, retain:
- provider and operation identifiers;
- request/response references with secrets removed;
- source prompt and approved reference inputs;
- model/version and generation metadata;
- original filename, MIME type, size and SHA-256;
- retrieval timestamp and destination path;
- technical validation results;
- reviewer and decision evidence.

Technical validation is format- and destination-specific. Examples:
- 3D: file parse, scale/units, polygon count, topology, normals, UVs, materials, texture dimensions, rig/animation integrity and engine/DCC import.
- Image: decode, dimensions, color space, alpha, resolution and target usage.
- Video: decode, codec, frame rate, duration, dimensions, audio and target pipeline compatibility.

Creative approval is separate from technical validation. A valid GLB is not automatically a good character; a high-resolution image is not automatically approved concept art.

## Source-control provider integration

Source-control hosting is project-scoped and provider-neutral. The framework repository's host must not determine the active project's host. Keep local Git transport separate from forge APIs. GitHub and GitLab adapters expose normalized SCM capabilities; GitLab.com and GitLab Self-Managed use the same adapter with configurable instance URLs. See [Source Control Provider Abstraction](source-control-provider-abstraction.md) for the contract and staged rollout.

## 7. Integration with existing CCGS

- Keep the Creative Director as the creative request entry point where the existing workflow assigns that role.
- Use Technical Director / Production Manager governance already defined by the project; do not create duplicate permanent agents merely to own ERC/TCR.
- Prefer shared scripts/contracts and focused provider adapters over embedding vendor-specific behavior into every agent.
- Existing skills declare requirements and consume structured readiness/routing results.
- The Control Center displays source-backed status and approval requests; it does not invent provider state or bypass the CLI/governance layer.
- Keep the existing root `project.yaml` semantics unchanged. Do not repurpose it as a workspace registry. Provider secrets belong in an approved secret store or environment injection, never committed YAML.
- Respect the current documented limitation that multi-project discovery/context propagation is incomplete. Any future project-specific configuration must be resolved only after explicit project selection.

## 8. Observability and audit

Every check, routing decision and provider operation records:
- correlation/mission ID;
- project ID and resolved root;
- actor/agent and operation;
- provider/adapter and capability;
- permission classes and approval reference;
- timestamp, duration and outcome;
- artifact references and SHA-256 where relevant;
- redacted error details.

Logs must not include credentials, full secret-bearing environment dumps or private provider payloads beyond what the mission needs.

## 9. Rollout plan

1. **Contract and audit:** inspect existing architecture, skills, hooks, project configuration and MCP discovery; document overlaps and gaps. No code changes.
2. **Read-only ERC:** implement host/project/tool inspection and machine-readable reports; test missing, degraded and blocked cases.
3. **TCR schema and resolver:** validate registry schema, provider declarations, capability matching and `NO_ELIGIBLE_PROVIDER`.
4. **Provider discovery adapters:** add Meshy/Higgsfield only after verifying actual exposed operations, auth and non-billable health checks.
5. **Artifact intake:** retrieval, hashing, format validation and separate creative approval.
6. **Workflow integration:** connect one low-risk mission end to end before broad rollout.
7. **Control Center presentation:** surface actual readiness, provider status, routing and approval evidence.
8. **Cross-platform validation:** tests on supported OS/shell environments and regression tests for existing workflows.

Do not implement every phase in one change. Each increment needs acceptance criteria, tests, documentation and an explicit approval gate where policy requires it.

## 10. Acceptance criteria for operational claims

Do not claim ERC/TCR is operational until:
- a mission can declare required capabilities;
- ERC resolves the correct project and checks only required tools;
- readiness statuses distinguish missing, unavailable, auth-required and blocked states;
- TCR maps only discovered/verified provider operations;
- no eligible provider produces a deterministic blocker;
- billable/external/destructive operations are blocked without approval;
- secrets never enter committed configuration or logs;
- provider absence does not break unrelated workflows;
- artifact integrity and technical validation are evidenced;
- tests cover positive, negative, degraded and interrupted flows;
- the Control Center displays backend-observed results rather than mock values.
