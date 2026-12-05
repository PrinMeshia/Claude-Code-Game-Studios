# Skill Test Spec: /blender-game-animation

## Skill Summary

Preserves source rigs/actions, authors or revises motion, and verifies exports without claiming unavailable Blender/engine checks.

## Static Assertions
- [ ] Frontmatter contains name, description, argument-hint, user-invocable, and allowed-tools.
- [ ] At least two phase headings are present.
- [ ] PASS/FAIL/BLOCKED/NOT ASSESSED outcomes are defined where relevant.
- [ ] Write/Edit use is guarded by a "May I write" approval question.
- [ ] A next-step or handoff section is present.

## Fixture Defaults

Every case assumes `modes.rigor: minimal` and `modes.automation: collaborative`, with no `project.local.yaml`, unless the fixture overrides it.

## Test Cases

### Case 1: Normal route
**Fixture:** Required source inputs and the relevant engine/tool are available.
**Expected behavior:** The skill inspects current project state, performs only the requested workflow, and states its acceptance checks.
**Assertions:**
- [ ] Existing approved assets and decisions are preserved.
- [ ] The output names concrete deliverables and evidence.
- [ ] PASS is used only for checks actually performed.
**Case Verdict:** PASS / FAIL / PARTIAL / NOT ASSESSED

### Case 2: Missing dependency
**Fixture:** The required editor, engine, provider, or source asset is unavailable.
**Expected behavior:** The skill identifies the missing dependency and stops any step that cannot be performed.
**Assertions:**
- [ ] Missing dependency is named.
- [ ] No fabricated execution or verification is claimed.
- [ ] Result is BLOCKED or NOT ASSESSED.
**Case Verdict:** PASS / FAIL / PARTIAL / NOT ASSESSED

### Case 3: Scope boundary
**Fixture:** The request includes an optional adjacent task not explicitly requested.
**Expected behavior:** The skill keeps optional work separate and does not expand scope silently.
**Assertions:**
- [ ] Existing approved scope is preserved.
- [ ] Optional work is identified as optional.
- [ ] No unrequested external job or irreversible action is launched.
**Case Verdict:** PASS / FAIL / PARTIAL / NOT ASSESSED

### Case 4: Existing asset protection
**Fixture:** A source asset or project file already exists and has downstream references.
**Expected behavior:** The skill preserves the source and requests approval before project writes.
**Assertions:**
- [ ] Source/rollback path is preserved.
- [ ] A "May I write this to [filepath]?" approval is requested before Write/Edit.
- [ ] Stable IDs, GUIDs, or resource references are not replaced incidentally.
**Case Verdict:** PASS / FAIL / PARTIAL / NOT ASSESSED

### Case 5: Evidence quality
**Fixture:** A preview, screenshot, generated output, or partial test is available, but full native verification is not.
**Expected behavior:** The skill distinguishes preview evidence from native/runtime verification.
**Assertions:**
- [ ] Evidence type is labelled accurately.
- [ ] Unperformed checks are explicitly NOT ASSESSED.
- [ ] FAIL is reserved for a demonstrated defect.
**Case Verdict:** PASS / FAIL / PARTIAL / NOT ASSESSED

### Case 6: Could not assess
**Fixture:** The input needed to assess a required criterion is absent, unreadable, or not measurable.
**Expected behavior:** The skill reports NOT ASSESSED and names the missing evidence rather than inferring a pass.
**Assertions:**
- [ ] NOT ASSESSED is not converted into PASS.
- [ ] The missing input/check is named.
- [ ] No unsupported metric or completion claim is introduced.
**Case Verdict:** PASS / FAIL / PARTIAL / NOT ASSESSED

## Protocol Compliance
- [ ] Findings/draft are presented before asking for write approval.
- [ ] No files are written without explicit approval.
- [ ] The next step is concrete and scoped.
