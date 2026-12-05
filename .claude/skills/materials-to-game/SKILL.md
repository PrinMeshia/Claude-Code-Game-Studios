---
name: materials-to-game
description: "Create or apply PBR material maps and bake high-poly detail onto game meshes with UV, channel, colour-space and export checks."
argument-hint: "[material, mesh, bake or export task]"
user-invocable: true
allowed-tools: Read, Glob, Grep, AskUserQuestion, Write, Edit
model: sonnet
---

# Materials to Game

Adapted from Mr. Mak Workspace release/0.6.6; see `docs/skills-upstream/mr-mak-workspace-0.6.6.md`.

## Phase 1: Identify the operation

Distinguish material-map generation, retexturing an existing mesh, and high-to-low baking. Confirm the selected engine, target renderer, mesh ownership, UV state, texture budget, material channel convention, and available tools. Keep supplied geometry unchanged when only a material change is requested. Do not assume Blender or a remote generation provider is installed.

## Phase 2: Prepare the source and target

Preserve the textured high-poly source. Choose the target budget from asset role, silhouette, camera distance, and engine constraints. Create a separate low-poly target; inspect thin parts, hard edges, and silhouette. Unwrap and check texel density, seams, overlap, and padding.

## Phase 3: Bake and validate maps

Verify cage/ray distance, transforms, and selected-to-active direction before trusting a bake. Identify base colour, normal, roughness, metalness, and packed channels explicitly. Colour maps and data maps require the correct colour-space settings. Check normal orientation in the target renderer.

## Phase 4: Export and reimport

Export the intended mesh and maps. Reimport from a clean/alternate directory or a fresh engine session. Check material links, scale, silhouette, texture resolution, compression, and target lighting. A smaller file alone is not proof of a successful optimization.

Before changing project files, present the full path list and ask: "May I write this to [filepath]?" Preserve original meshes and existing resource identifiers.

## Verdict and handoff

PASS requires a verified target-engine material and import. FAIL requires a reproduced visual or technical defect. NOT ASSESSED is required when the source mesh, UV data, target engine, or required measurement is missing.

## Next step

Deliver source/target mesh paths, bake settings, channel mapping, texture formats, reimport evidence, and open issues. Route rigging or animation work to the corresponding CCGS animation skill.
