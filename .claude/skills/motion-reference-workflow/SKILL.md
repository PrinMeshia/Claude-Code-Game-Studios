---
name: motion-reference-workflow
description: "Prepare and select character-motion references or transfer approved motion between references while keeping timing, contacts and appearance decisions explicit."
argument-hint: "[motion reference, action, character or clip]"
user-invocable: true
allowed-tools: Read, Glob, Grep, AskUserQuestion, Write, Edit
model: sonnet
---

# Motion Reference Workflow

Adapted from Mr. Mak Workspace release/0.6.6; provider-specific execution instructions were removed.

## Phase 1: Resolve the reference task

Determine whether the user needs a character reference video for authored animation or human footage for a later motion-capture workflow. Establish opening pose, action, contact point, recovery, duration, and camera. Use the approved character identity. Before requesting a new clip, verify the first-frame pose rather than relying on a model to invent it.

## Phase 2: Select and produce the reference

Choose the provider/model from the user's selection or current discovery. If no generation tool is connected, produce a concise prompt/shot specification and mark generation NOT ASSESSED. Keep the candidate count proportional to the task; do not impose a costly fixed batch. Preserve camera and timing for appearance transfer; use the accepted motion as authority rather than recreating the action from text.

## Phase 3: Review motion evidence

Review support changes, strike readability, foot contact, impossible joints, interpenetration, unwanted camera motion, and loop seams. For fast actions, inspect denser samples around contact. A generated human-looking video is not captured skeleton data; motion-capture extraction and its quality checks are separate work.

Keep candidate IDs, source, prompt/edit intent, provider/model, local result, observed problems, and decision in a take ledger. Distinguish generated, reviewed, selected, and approved. Preserve longer source motion when making a shorter gameplay variant, and record event times in seconds as well as frames.

## Phase 4: Handoff to animation

Keep the selected take identity and event markers stable when handing off. Ask: "May I write this to [filepath]?" before creating or editing project files. Do not replace an approved motion reference with a new performance merely because its appearance is cleaner.

## Verdict and next step

PASS requires readable contacts and continuity against the stated reference criteria. FAIL means a required action/contact or identity condition is visibly broken. NOT ASSESSED means the source video or adequate frame evidence is unavailable. Deliver the take ledger and route approved motion to `blender-game-animation` or `game-animation-integration`.
