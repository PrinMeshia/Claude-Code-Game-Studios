# Source Control Provider Abstraction

**Status:** Architecture contract / staged integration proposal  
**Scope:** Provider-neutral source control for CCGS-managed projects  
**Initial target:** GitLab.com for City of Void (`covLab`)  
**Compatibility target:** GitLab Self-Managed and GitHub  
**Implementation status:** Not implemented by this document

## 1. Decision

CCGS must distinguish the framework repository from the repository of the active project.

- The CCGS framework remains hosted publicly on GitHub.
- A game project such as City of Void may be hosted independently on GitLab.
- Other projects may use GitHub, GitLab.com or GitLab Self-Managed.
- The active project declares its source-control provider. Agents must not infer it from the CCGS framework's remote, the current user's preferred host, or a hard-coded default.

The source-control integration is provider-neutral at the workflow boundary. GitHub and GitLab are adapters implementing the same CCGS contracts.

GitLab.com and GitLab Self-Managed are **one provider family** with per-instance configuration. They are not separate provider implementations.

## 2. Three distinct layers

Do not collapse these responsibilities:

| Layer | Responsibility | Example |
|---|---|---|
| Local Git | Working tree, local branches, commits, diff, tags, fetch/push transport | Git CLI |
| Forge provider | Remote repository metadata, merge requests / pull requests, issues, pipelines, reviews | GitLab API adapter or GitHub API adapter |
| Project context | Selects the project root, repository identity and provider instance | Selected project's `project.yaml` |

Git CLI operations should remain provider-independent wherever possible. A remote URL is useful evidence of the configured transport, but it is not sufficient to authorize remote API operations or identify every project integration.

Forge-specific features must be invoked through an adapter, not by embedding GitHub/GitLab API calls in agents or generic skills.

## 3. Project-level configuration contract

When multi-project context resolution is implemented, each project may declare a source-control block in its own `project.yaml`.

Illustrative configuration (not yet a validated schema):

```yaml
source_control:
  provider: gitlab
  instance_ref: gitlab-com
  project_path: PrinMeshia/covLab
  remote_name: origin
  default_branch: main
```

Rules:

- `provider` is a stable adapter identifier: `github` or `gitlab`.
- `instance_ref` references a separately configured, secret-free provider instance.
- `project_path` is the canonical namespace/project path used by the forge API. It may contain nested groups.
- `remote_name` identifies the local Git remote used for fetch/push. The remote URL must be inspected and checked against the configured provider and project identity.
- `default_branch` is project metadata and must be verified against the remote rather than blindly assumed.
- Credentials never belong in `project.yaml`.
- A project may use Git locally without an API token; API-backed capabilities remain unavailable until authentication is configured.
- Multiple remotes may exist. The selected source-control remote must be explicit; do not silently choose the first remote or assume `origin`.

Do not add this block to the CCGS root `project.yaml` as a workspace-wide setting. The existing multi-project architecture says child-project configuration owns project settings, while the current runtime still operates in single-project-root mode. Do not claim project-level provider selection is operational until context propagation and isolation tests are complete.

## 4. Provider instance configuration

Provider instances are configured outside project files. A project refers to an instance by a non-secret identifier.

### GitLab

- GitLab.com default instance URL: `https://gitlab.com`.
- GitLab Self-Managed: administrator/user-supplied HTTPS base URL.
- API root: `<instance-base-url>/api/v4`, unless a verified deployment configuration requires a different API root.
- Support an instance deployed below a relative URL path; do not assume the hostname is the entire base URL.
- Normalize trailing slashes and validate HTTPS by default. Any HTTP exception must be an explicit local-development policy.
- Resolve nested group/project paths safely and URL-encode path segments for API requests.
- Discover the server version and endpoint capabilities where possible. Do not assume every GitLab release, edition, tier or administrator configuration exposes identical features.

### GitHub

- GitHub.com and GitHub Enterprise Server are instances of the GitHub provider family.
- Keep the API base URL configurable for Enterprise Server.
- Discover supported API behavior rather than treating GitHub.com-specific endpoints as universal.

Example secret-free instance declarations:

```yaml
schema_version: 1
instances:
  - id: gitlab-com
    provider: gitlab
    base_url: https://gitlab.com
    api_version: v4
    auth:
      method: token
      secret_ref: env:CCGS_GITLAB_TOKEN
    enabled: false

  - id: gitlab-self-hosted
    provider: gitlab
    base_url: https://gitlab.example.net/gitlab
    api_version: v4
    auth:
      method: token
      secret_ref: env:CCGS_GITLAB_SELF_HOSTED_TOKEN
    enabled: false

  - id: github-com
    provider: github
    base_url: https://github.com
    api_base_url: https://api.github.com
    auth:
      method: token
      secret_ref: env:CCGS_GITHUB_TOKEN
    enabled: false
```

This is an example contract only. The actual secret store, token scopes and supported authentication flows must be validated during implementation. Never write token values to YAML, logs, mission state, test fixtures or reports.

## 5. Capability contract

Agents request stable CCGS capabilities, never provider-specific endpoint names.

Initial read/write capability candidates:

| Capability | Meaning | Default permission |
|---|---|---|
| `scm.repository.inspect` | Read repository identity, visibility and default branch | `READ_ONLY` |
| `scm.branches.list` | List remote branches | `READ_ONLY` |
| `scm.merge_requests.list` | List pull requests / merge requests | `READ_ONLY` |
| `scm.merge_requests.create` | Create a PR / MR | `EXTERNAL_WRITE` |
| `scm.merge_requests.review` | Submit a review or review comment | `EXTERNAL_WRITE` |
| `scm.merge_requests.merge` | Merge a PR / MR | `EXTERNAL_WRITE`, `DESTRUCTIVE` |
| `scm.issues.list` | List issues | `READ_ONLY` |
| `scm.issues.create` | Create an issue | `EXTERNAL_WRITE` |
| `scm.pipelines.inspect` | Read pipeline status and jobs | `READ_ONLY` |
| `scm.pipelines.retry` | Retry a pipeline or job | `EXTERNAL_WRITE` |

The Git CLI remains responsible for local operations such as status, diff, local branch creation and local commits. Remote push is an external mutation and must be governed as such.

Provider adapters advertise only capabilities confirmed by discovery and instance compatibility checks. A capability listed in the registry is not evidence that an instance supports it.

## 6. Normalized provider contract

The adapter layer should expose normalized records with provider-specific metadata retained separately.

Minimum normalized concepts:

- Repository: provider, instance ID, canonical project path, web URL, default branch, visibility, archived state.
- Branch: name, commit SHA, protected state when available.
- Change request: common ID, provider-native ID, title, source/target branch, state, author, web URL, mergeability when available.
- Issue: common ID, provider-native ID, title, state, labels, assignees and web URL.
- Pipeline: common ID, provider-native ID, ref/SHA, state, created/updated timestamps and web URL.

Do not erase provider-native identifiers or unsupported/unknown fields. Normalize common semantics while preserving raw provider data in a controlled diagnostic field.

Map GitHub Pull Requests and GitLab Merge Requests to the CCGS concept `merge_request`; preserve their native terminology in UI labels and links.

## 7. Authentication and permissions

- Support token injection through environment variables or an approved secret manager.
- Prefer least-privilege tokens and document required scopes for each capability.
- Separate local Git transport credentials (SSH agent / credential manager) from forge API credentials.
- Never inspect, print, persist or transmit the raw token value for diagnostics.
- A successful `git fetch` does not prove API authentication works.
- A successful API read does not prove push permission.
- Probe permissions per capability where safely possible.
- Missing credentials must yield `AUTH_REQUIRED`, not a fallback to a different user's account or provider.

## 8. Compatibility and error model

The adapter must distinguish at least:

- `AUTH_REQUIRED`
- `PERMISSION_DENIED`
- `INSTANCE_UNAVAILABLE`
- `UNSUPPORTED_CAPABILITY`
- `VERSION_INCOMPATIBLE`
- `RATE_LIMITED`
- `RESOURCE_NOT_FOUND`
- `CONFIGURATION_MISMATCH`
- `NETWORK_ERROR`

Do not treat every HTTP 404 as proof that an endpoint is unsupported: private-resource access and routing configuration can also produce not-found responses.

For GitLab Self-Managed, feature availability can vary with server version, edition/tier, configuration and permissions. Use capability discovery and safe probes; do not hard-code GitLab.com behavior as universal.

## 9. Security boundaries

- Never send project source, assets or private metadata to a forge API unless required by the requested operation.
- API operations must target the selected project's verified repository identity.
- Before any remote write, show the provider, instance, repository, operation and expected effect.
- Require explicit approval for external writes, merges, releases, deletion, permission changes and other destructive operations unless an explicit project policy already authorizes the exact action.
- Do not use the public CCGS GitHub token to access or mutate a GitLab project.
- Do not expose private project URLs, issue titles, commit messages or branch names in public CCGS logs or telemetry.

## 10. ERC and TCR integration

ERC should inspect only the source-control requirements declared by the mission:

- Git executable and version;
- selected project Git root and working-tree state;
- selected remote name and sanitized remote host/path;
- provider instance reachability;
- API version/server version where safely available;
- authentication readiness without revealing credentials;
- required capability permissions;
- LFS availability and project-specific LFS requirements when relevant.

TCR should resolve the requested `scm.*` capability to the configured provider instance, then enforce compatibility, permission and approval policy.

Git LFS is a separate project requirement from forge API availability. A repository can have a working GitLab API connection while LFS transfer is unavailable or over quota. Record those states independently.

## 11. Acceptance criteria

The provider abstraction is not implemented until evidence demonstrates:

1. A GitHub-backed fixture and a GitLab-backed fixture can be selected independently.
2. The same generic skill can inspect both without provider-specific branching.
3. GitLab.com and a supported GitLab Self-Managed test instance use the same adapter with different instance configuration.
4. A GitLab instance using a relative URL path is handled correctly, or explicitly reported unsupported.
5. The adapter correctly handles nested GitLab namespaces.
6. Missing token, expired token, insufficient scope, unavailable host and rate limiting produce distinct outcomes.
7. Unsupported capabilities are reported without failing unrelated workflows.
8. Local Git operations remain usable without forge API credentials where transport permits.
9. Project identity mismatch blocks remote writes.
10. Secret scanning confirms no credential value is written to tracked files, logs or mission state.
11. Existing GitHub workflows remain backward compatible.
12. Multi-project context isolation tests prove that the selected project's provider is used, never the framework repository's provider by accident.

## 12. Delivery stages

1. **Contract and inventory:** audit existing Git/forge assumptions and finalize provider-neutral interfaces.
2. **Configuration and validation:** add validated instance and project configuration schemas, secret references and remote identity checks.
3. **GitLab adapter:** implement read-only repository, branch, MR, issue and pipeline inspection against GitLab.com.
4. **GitHub adapter alignment:** map existing GitHub operations to the same interface without regressing current workflows.
5. **Self-Managed compatibility:** test a second instance, including version and relative-path differences.
6. **Governed writes:** add branch push, MR/issue creation, reviews and merge only behind capability-specific approval gates.
7. **Project migration:** migrate City of Void only after its remote, LFS, branch protections, backups and repository history are verified.

No stage may silently change a project's remote, rewrite history, migrate files, push, merge or delete a repository.
