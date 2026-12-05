---
name: game-vfx-workflow
description: "Develop gameplay effects from references through an engine integration contract, including event timing, lifecycle, readability and native review."
argument-hint: "[combat, status, environment or object effect]"
user-invocable: true
allowed-tools: Read, Glob, Grep, AskUserQuestion, Write, Edit
model: sonnet
---

# Game VFX Workflow

Adapted from Mr. Mak Workspace release/0.6.6; see `docs/skills-upstream/mr-mak-workspace-0.6.6.md`.

## Phase 1: Establish gameplay meaning

Inspect the effect's gameplay purpose, target camera, current capture, animation, event ownership, and visibility code before promising a trigger. Separate reference material, proposed motion, and implemented effects. A diagram or generated concept does not prove engine timing, cleanup, or rendering cost.

Describe each effect by purpose, shape, colour, attachment, timing, intensity, and state. Distinguish continuous status from one-shot events. Make attachment space explicit: a socket-following aura differs from a released world-space trail.

## Phase 2: Define event and lifecycle contract

Read `references/implementation.md`. Record stable effect IDs, trigger/state owner, recipient, local/world space, begin/hold/end conditions, scale basis, visibility rule, and resource owner. Use real release/contact markers from accepted animation or gameplay time. A projectile owns its travel; confirmed contact owns its impact. A cancelled windup must not schedule a hit effect.

Specify spawn location, ownership, fade behavior, and cleanup on death, cancellation, despawn, scene unload, teleport, pooled reuse, and project-specific visibility/storage transitions. Do not use a bounding box alone as proof of valid surface contact.

## Phase 3: Protect rendering and gameplay

Use shared materials and bounded pools where appropriate. Restore only this effect's material contribution; preserve team tint, hit flashes, and other active states. Measure transparent overlap, active particles, material instances, allocations, and frame cost on the actual target as appropriate. Do not add damage, buffs, or balance changes as incidental VFX work.

## Phase 4: Review and deliver

Capture a real OFF/ON comparison at the same gameplay zoom, camera, action, and relevant conditions. Check bright/dark terrain, moving targets, selected units, crowd overlap, and cleanup. Keep concept approval, native verification, and owner acceptance distinct.

If files must be written, show the paths and ask: "May I write this to [filepath]?" before Write/Edit. Report PASS only for performed checks; use FAIL for a demonstrated defect and NOT ASSESSED when engine access or evidence is missing.

## Next step and handoff

Deliver the selected appearance, motion contract, event source, resource lifecycle, editable asset paths, performance observations, native capture, and unresolved decisions.
