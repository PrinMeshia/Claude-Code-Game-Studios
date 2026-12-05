---
name: character-sheet-pipeline
description: "Prepare a consistent, modeling-ready character reference pack from an approved character image, preserving identity, pose and asset scope."
argument-hint: "[character reference and requested views/parts]"
user-invocable: true
allowed-tools: Read, Glob, Grep, AskUserQuestion, Write, Edit
model: sonnet
---

# Character Sheet Pipeline

Adapted from Mr. Mak Workspace release/0.6.6; see `docs/skills-upstream/mr-mak-workspace-0.6.6.md`. Provider-specific prompts and model defaults were intentionally removed.

## Phase 1: Inspect and inventory

Treat the user's approved reference as the authority. Identify anatomy, symmetry, pose, accessories, and downstream modeling use. Propose a part inventory before extraction. Preserve the approved scope; optional side/back views and turntables require explicit task scope.

## Phase 2: Prepare the front reference

Create or request a strict-front, full-body A-pose reference only when image generation/editing is explicitly requested and the chosen tool is available. Keep camera, pose, lighting, background, and character identity consistent. Do not silently substitute a provider or model. The reference should show the entire silhouette, visible hands/feet, neutral lighting, and no unrequested props.

## Phase 3: Extract approved parts

Extract only approved parts from the same accepted source: body, paired items, accessories, and hair as applicable. Maintain front camera and consistent scale. Do not turn isolated props into hero shots or add equipment absent from the source. Keep texture creation, rigging, and mesh generation as later tasks unless requested.

## Phase 4: Review and package

Inspect each output for identity drift, pose, missing parts, perspective drift, lighting changes, and unintended additions. Record PASS, soft failure, or FAIL with reasons. Retry only within the task's stated budget; escalate repeated failure instead of looping indefinitely. Keep prompt, provider/model when used, source hash, local path, and review decision together.

If project files must be written, present the proposed file list and ask: "May I write this to [filepath]?" before Write/Edit.

## Verdict and next step

PASS means the pack meets the requested reference criteria; FAIL means a required criterion is visibly broken; NOT ASSESSED means no usable source or inspection evidence was available. Deliver an inventory identifying approved sources, derivative outputs, rejected takes, and later dependencies. Route mesh creation to the selected 3D workflow.
