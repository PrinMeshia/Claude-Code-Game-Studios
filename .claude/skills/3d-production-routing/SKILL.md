---
name: 3d-production-routing
description: "Route a 3D/game-art request to the CCGS asset, animation, material, VFX or visual-review workflow that fits the deliverable."
argument-hint: "[asset, reference, animation, VFX or 3D task]"
user-invocable: true
allowed-tools: Read, Glob, Grep, AskUserQuestion, Write, Edit
model: sonnet
---

# 3D Production Routing

Adapted from Mr. Mak Workspace release/0.6.6; see `docs/skills-upstream/mr-mak-workspace-0.6.6.md`.

## Phase 1: Identify the deliverable

Classify the requested output before choosing a workflow: reference image, character sheet, editable mesh, PBR material, rigged animation, engine-integrated clip, VFX, or native visual review. Inspect the existing asset and the selected CCGS engine before recommending a route. Do not assume a provider, MCP, CLI, Blender installation, or editor bridge is connected.

| Deliverable | CCGS skill |
| --- | --- |
| Explore/edit an approved image reference | `image-reference-workflow` |
| Build a modeling-ready character reference pack | `character-sheet-pipeline` |
| Prepare Blender rig/animation source and export | `blender-game-animation` |
| Integrate clips and transitions into runtime gameplay | `game-animation-integration` |
| Design event-driven game effects | `game-vfx-workflow` |
| Create/review materials and bake-down | `materials-to-game` |
| Verify a visual change in the real game | `gameplay-visual-review` |
| Study motion references | `motion-reference-workflow` |

## Phase 2: Check dependencies and scope

Read the selected skill and its referenced files. Check the project's engine, version, coordinate conventions, asset paths, import pipeline, source-control state, and available tools. If a dependency is missing, report it as BLOCKED or NOT ASSESSED; do not imply that a remote account or local editor is available.

Separate concept approval, source-asset completion, engine import, runtime behavior, and owner acceptance. A generated image or successful export is not proof of a game-ready asset.

## Phase 3: Route and hand off

Select the smallest workflow that covers the deliverable. Keep optional generation, extra views, retopology, rigging, and engine integration out of scope unless requested. Preserve approved source files and stable asset identifiers.

If the task requires writing project files, show the proposed paths and ask: "May I write this to [filepath]?" before using Write or Edit. Multi-file changes require approval for the complete changeset.

## Phase 4: Verify the route

Use the selected skill's acceptance checks. Report PASS only for checks actually performed. Use FAIL for a demonstrated defect and NOT ASSESSED when required engine access, source data, or evidence is absent.

## Next step and handoff

Name the selected skill, required inputs, unavailable dependencies, and first acceptance check. Do not claim execution or integration merely because a route was selected.
