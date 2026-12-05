---
name: gameplay-visual-review
description: "Verify a game visual change with controlled native captures, targeted behavior checks and a reviewable evidence record."
argument-hint: "[animation, VFX, HUD, terrain or scene change]"
user-invocable: true
allowed-tools: Read, Glob, Grep, AskUserQuestion, Write, Edit
model: sonnet
---

# Gameplay Visual Review

Adapted from Mr. Mak Workspace release/0.6.6; see `docs/skills-upstream/mr-mak-workspace-0.6.6.md`.

## Phase 1: Select the baseline and scenario

Read the requested change and accepted baseline. Choose a short scenario capable of revealing the difference. Preserve the current scene and unrelated systems. Inspect editor state before taking control and coordinate if another worker is using the same editor. Do not restart an active tool merely to capture evidence.

## Phase 2: Build a fair comparison

Use the actual game camera, lighting, materials, and normal playback speed. Keep seed, subjects, route/action, and framing comparable for OFF/ON or before/after captures. Record unavoidable differences. Slow-motion close-ups are diagnostic evidence, not a substitute for normal gameplay zoom.

Keep a review lab on the production code path. Do not replace it with a separate demonstration implementation. If synthetic input is required, separate it from physical devices and restore prior input settings.

## Phase 3: Check appearance and behavior separately

For animation, inspect contact, seams, interrupted transitions, and responsive controls. For VFX, inspect contrast, overlap, attachment, and cleanup. For UI, inspect readability, overflow, input blocking, and real runtime state. For terrain, inspect scale, grounding, traversal, and camera framing.

Counters, hashes, and saved values can prove wiring or unchanged inputs; they do not prove visual quality. A screenshot does not prove a timed transition. Browser mockups do not prove native rendering or performance.

## Phase 4: Record the verdict

Record source revision, saved configuration, exact scenario, capture type, observations, and remaining issues. Label generated art, browser studies, isolated engine previews, and native gameplay captures accurately. Report PASS only for verified criteria, FAIL for a reproduced regression, and NOT ASSESSED when the necessary native evidence is unavailable.

Ask: "May I write this report to [filepath]?" before creating or editing a report file.

## Next step and handoff

Provide a concise evidence record and route technical defects to the owning CCGS skill or engine specialist. User acceptance remains separate from agent verification.
