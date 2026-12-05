---
name: game-animation-integration
description: "Integrate approved character clips into runtime movement and combat systems with correct facing, gait phase, event timing and interruption behavior."
argument-hint: "[engine, character, clips or runtime animation issue]"
user-invocable: true
allowed-tools: Read, Glob, Grep, AskUserQuestion, Write, Edit
model: sonnet
---

# Game Animation Integration

Adapted from Mr. Mak Workspace release/0.6.6; see `docs/skills-upstream/mr-mak-workspace-0.6.6.md`.

## Phase 1: Inspect the runtime authority

Start with the approved rig, runtime export, clip manifest, animation player, movement controller, and gameplay event authority. Confirm forward/up axes, scale, bone paths, bind pose, import type, clip ranges, loop flags, root-motion policy, and event times. Identify which system owns translation and yaw; applying controller rotation and the same authored turn twice creates a false turn.

## Phase 2: Define transition behavior

Separate authored facing, controller facing, translation, gait phase, and speed recovery. Do not change base movement speed, attack cadence, navigation responsiveness, or balance as an incidental animation fix. A character should remain responsive to new movement or combat orders during a turn.

When a partial turn causes a foot swap, compare the evaluated exit pose with sampled gait phases in a shared body-local space, excluding world placement and controller yaw. Select a nearby phase at handoff and advance normally. Match the method to the actual anatomy; do not assume every rig is bipedal.

## Phase 3: Bind gameplay events

Use real contact/release markers and the authoritative gameplay clock. Verify whether the engine's animation system dispatches imported events; do not assume it does. Cancellation must suppress events that have not occurred. Check attack variants, death, pauses, disable/re-enable, repeated commands, and transitions between movement states.

## Phase 4: Validate in engine

Test small/large and left/right turns, reversed turns, Walk/Run exits, Stop/arrival, turn-to-attack, death, pause/resume, and any project-specific storage flow. Inspect intermediate transforms during finite transitions. Verify normal-speed playback from the game camera as well as isolated clips. Preserve existing prefab/resource identifiers and unrelated gameplay values.

For edits, list affected files and ask: "May I write this to [filepath]?" before Write/Edit. Preserve a rollback path and avoid replacing imported assets unnecessarily.

## Verdict

PASS requires verified runtime transitions and event behavior. FAIL requires a reproduced defect. NOT ASSESSED is the correct verdict when engine execution, event traces, or source clips are unavailable.

## Next step and handoff

Deliver the bone/clip mapping, transition ownership, event markers, test scenarios, native captures, and remaining risks. If source motion needs revision, route to `blender-game-animation`.
