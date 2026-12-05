# Mr. Mak Workspace skill integration

Source: [witnesstodark/mr-mak-workspace](https://github.com/witnesstodark/mr-mak-workspace/tree/release/0.6.6), ref `release/0.6.6`.

CCGS imports selected skill workflows from `.agents/skills/` at release `0.6.6`, then adapts their instructions and frontmatter for CCGS conventions. The source release contains 20 skills. This integration adds 9 focused skills; it deliberately does not import provider/account-specific workflows, the Mr. Mak Workspace authoring system, its video/dictation utilities, or the large standalone `img2threejs` implementation.

## Selection and exclusions

Included: `3d-production-routing`, `blender-game-animation`, `character-sheet-pipeline`, `game-animation-integration`, `game-vfx-workflow`, `gameplay-visual-review`, `image-reference-workflow`, `materials-to-game`, `motion-reference-workflow`.

Not imported as standalone skills because CCGS already has broader workflows covering the same responsibility: `game-audio-workflow` (CCGS `team-audio`), `game-level-design` (CCGS `team-level`), `game-ui-workflow` (CCGS `ux-design` and `team-ui`), `feature-handoff` (CCGS development/story handoff), and `plan` (CCGS planning/orchestration).

Not imported due to external product/account assumptions or oversized scope: `fal-ai-generation`, `higgsfield-workflow`, `video-watch`, `voice-dictation-setup`, `workspace-authoring`, and `img2threejs`. Provider-specific prompts and model IDs were removed from the included image/motion/reference workflows. No external MCP, API key, CLI, or editor is implied to be connected.

## Integration rules

- CCGS remains the source of truth for project configuration, engine selection, agent coordination, quality gates, and approval protocol.
- The imported workflows are subordinate specialist skills; use existing CCGS team skills for orchestration.
- Do not claim Blender/engine execution unless the relevant local tool is available and the check was performed.
- All project writes remain subject to the CCGS ask-before-write protocol.
- Skill test catalog entries are added with blank result fields. Static/spec tests have not been executed by this GitHub-only integration.

## Upstream license

The upstream repository's `LICENSE` at the selected release is MIT:

> MIT License
>
> Copyright (c) 2026 Mr. Mak Workspace contributors
>
> Permission is hereby granted, free of charge, to any person obtaining a copy
> of this software and associated documentation files (the "Software"), to deal
> in the Software without restriction, including without limitation the rights
> to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
> copies of the Software, and to permit persons to whom the Software is
> furnished to do so, subject to the following conditions:
>
> The above copyright notice and this permission notice shall be included in all
> copies or substantial portions of the Software.
>
> THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
> IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
> FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
> AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
> LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
> OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
> SOFTWARE.
