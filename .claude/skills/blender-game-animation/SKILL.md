---
name: blender-game-animation
description: "Rig and animate supplied game characters in Blender, preserve approved source work, and prepare a verified runtime export."
argument-hint: "[character, rig, clip or animation task]"
user-invocable: true
allowed-tools: Read, Glob, Grep, AskUserQuestion, Write, Edit
model: sonnet
---

# Blender Game Animation

Adapted from Mr. Mak Workspace release/0.6.6; see `docs/skills-upstream/mr-mak-workspace-0.6.6.md`.

## Phase 1: Inspect the source and target

Confirm Blender is available before promising native edits. Inventory the supplied mesh, armature, actions, constraints, NLA tracks, reference media, units, forward/up axes, frame rate, clip ranges, root-motion policy, and target engine import settings. Preserve an untouched source copy. Do not regenerate a supplied model as an incidental step.

## Phase 2: Rig and validate deformation

Place joints according to anatomy and intended motion. Establish stable bone rolls, bend directions, naming, and hierarchy. Treat automatic weights as a starting point: inspect disconnected islands, opposite-side influence, shoulders, hips, rigid accessories, and joint extremes. Normalize after pruning and respect the target engine's influence limit. Test extreme poses before authoring a full action library.

## Phase 3: Author and revise motion

Block support changes, contact, impact, and recovery before secondary motion. Verify foot/hand contact against the deformed geometry. Compare source references and authored motion at matching event times. Preserve approved actions when making revisions. Check interpolation, constraints, nearby frames, and loop seams before adding more keys.

Store clip duration and event times in seconds as well as frames. Use `duration = (last_frame - first_frame) / fps`. Changing FPS alone changes playback speed; resample in time when converting a clip. Keep source actions separate from compact gameplay variants.

## Phase 4: Bake, export and verify

Keep the control rig editable and bake evaluated motion onto a separate runtime skeleton when required. Export only intended meshes, runtime bones, and clips. Verify axis, scale, bind pose, clip ranges, loop flags, root motion, material assignments, and import settings in the target engine. Reopen the saved Blender file and test ordinary playback; a render alone does not prove a usable authoring file.

If project files must be written, present the file list and ask: "May I write this to [filepath]?" before Write/Edit. Do not overwrite approved assets or GUIDs without explicit approval.

## Verdict and evidence

Report PASS only after source, export, and target-engine checks that were actually performed. Report FAIL for a reproduced defect and NOT ASSESSED when Blender, the engine, or the required source is unavailable. A clean Blender preview is not engine verification.

## Next step and handoff

Deliver the rig/clip mapping, source and export paths, event markers, import settings, native evidence, and unresolved issues. Route runtime transitions to `game-animation-integration`.
