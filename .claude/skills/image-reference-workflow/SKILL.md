---
name: image-reference-workflow
description: "Explore image concepts or make faithful edits to approved references for game-art and 3D production while preserving selected design decisions."
argument-hint: "[concept exploration or exact reference edit]"
user-invocable: true
allowed-tools: Read, Glob, Grep, AskUserQuestion, Write, Edit
model: sonnet
---

# Image Reference Workflow

Adapted from Mr. Mak Workspace release/0.6.6; provider-specific execution instructions were removed.

## Phase 1: Choose exploration or editing

Exploration varies named design dimensions; editing preserves an accepted asset and changes a specific feature. Inspect supplied images before selecting the operation. Respect the user's chosen provider, model, output count, aspect ratio, and intended use. If no image tool or provider is connected, prepare a brief/prompt only and state that generation was not performed.

## Phase 2: Define the visual contract

For concepts, vary silhouette, construction, proportions, or palette deliberately. For edits, identify what must remain unchanged and the exact requested delta. Use the accepted image as input when the tool supports reference editing; do not claim a text-only reconstruction is a faithful edit. A multi-reference merge must state the role of each image.

Choose a camera appropriate to the deliverable. A hero concept may use dramatic framing; a modeling sheet needs readable parts and neutral light. Do not force one camera style on every task.

## Phase 3: Preserve provenance and review

Keep prompt, provider/model, seed when available, request ID, source paths/hashes, and downloaded outputs together. Review identity, framing, missing parts, unintended additions, and the requested change at full size. Keep rejected takes with reasons and preserve the selected take during revisions. A preview or remote job completion is not visual acceptance.

Ask: "May I write this to [filepath]?" before saving project assets or reports. Do not overwrite an approved source image.

## Verdict and next step

Report PASS only when the requested visual criteria were inspected, FAIL when the selected result violates them, and NOT ASSESSED when no output or inspection evidence exists. Deliver the selected reference, exact change contract, provenance, and any remaining modeling/reference-pack requirements.
