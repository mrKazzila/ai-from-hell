# AI from Hell — Polish Backlog

[Original in Russian](POLISH_BACKLOG.ru.md)

| Parameter | Value |
| --- | --- |
| Version | 0.1.0 |
| Document status | Approved |
| Milestone | M5 — Release Candidate |
| Priority | Stability and readability take precedence over decorative improvements |
| Related documents | [`ROADMAP.md`](../ROADMAP.md), [`MVP.md`](../MVP.md), [`GDD.md`](../GDD.md), [`ARCHITECTURE.md`](../ARCHITECTURE.md), [`AGENTS.md`](../../AGENTS.md) |

## 1. Purpose

This document records the additional stabilization and visual polish backlog for **AI from Hell** during M5. `docs/ROADMAP.md`, the acceptance matrix, and the approved game specifications retain their authority.

The goal is to make gameplay more reliable and easier to read after switching from a whole-house view to a `Camera2D` that follows the AI, while keeping the MVP scope intact.

Work covers the existing four-room house, its camera, spawn points, devices, the Developer NPC, the HUD, and the Web build. The winter main menu and the existing gameplay loop remain in place.

### 1.1. Sources of Truth

- **GDD** defines game mechanics, balance values, and UX rules.
- **MVP** defines required P0 functionality, acceptance criteria, and end-to-end scenarios.
- **ARCHITECTURE** defines scenes, components, interfaces, event order, and checks.
- **ROADMAP** defines milestones M0–M6, gates, and the overall review and acceptance process.
- **AGENTS.md** defines requirements for agents, tests, Git, and reporting.
- **This backlog** covers only the specific polish tasks `POL-01`–`POL-12`.

If a task requires changing approved rules, balance, timers, component interfaces, or scope, bring the proposed change to the project owner for a decision first. This backlog alone grants no approval for such changes.

## 2. Working Rules

1. Work in small iterations, with one agent session per iteration. Fix bugs found during acceptance in the same session.
2. Start with **P0**, then move to **P1**. Take on **P2** only when the core release requirements are met and stability is unaffected.
3. Before fixing a defect, reproduce it, identify the cause, and add a regression check where possible. Changes to detection, speeds, or timers need a confirmed reason.
4. Manual acceptance is separate from automated PASS results and successful Web export. Record `NOT TESTED` when browser smoke testing has not been performed.
5. For gameplay and visual tasks, give the project owner a working build and short manual verification steps. Moving to `DONE` requires the owner's confirmation.
6. Keep unrelated files free of cosmetic changes. Preserve the playable game rather than replacing it with one image, and avoid expensive graphical processing, network dependencies, and new game systems.
7. Update task statuses as work progresses through `TODO → IN PROGRESS → REVIEW → DONE`. If completion is impossible, use `BLOCKED` with the reason. Only the project owner confirms `DONE`.
8. Record actual iterations and test results in `docs/DEVLOG.md`. Confirmed defects and check results can also be recorded in `docs/qa/`.

## 3. Task Summary

| ID | Priority | Task | Dependencies | Status |
| --- | --- | --- | --- | --- |
| POL-01 | P0 | Camera2D and fair detection | None | DONE |
| POL-02 | P0 | Safe AI spawn points | None | DONE |
| POL-03 | P0 | Navigation and route reachability with the new camera | POL-01, POL-02 | DONE |
| POL-04 | P0 | Web smoke and round stability | POL-01–POL-03 | DONE |
| POL-05 | P1 | Decorative room details | POL-03 | DONE |
| POL-06 | P1 | Lightweight device animations | POL-04 | DONE |
| POL-07 | P1 | Developer NPC expressions and reactions | POL-04 | DONE |
| POL-08 | P1 | Anger Meter readability | POL-04 | DONE |
| POL-09 | P2 | Lighting and Sandbox glow | POL-05, POL-06 | DONE |
| POL-10 | P2 | Short UI transitions | POL-08 | DONE |
| POL-11 | P2 | Decorative particles and small interactions | POL-05, POL-06 | DONE |
| POL-12 | P2 | Short audio reactions | POL-06, POL-07 | DONE |

**P0** is a potential playthrough blocker that requires investigation and a fix if confirmed. **P1** is a noticeable improvement to readability or presentation. **P2** is optional decorative polish.

## 4. P0 — Gameplay Stabilization

### POL-01 — Camera2D and Fair Detection

**Goal** — Make exploration more engaging with a follow camera while keeping capture predictable.

**Checks**

- Smooth camera tracking in the study, kitchen, living room, and bedroom, including the passages between them.
- Camera bounds that prevent unwanted views outside the playable space, sudden jumps, and clipping of important objects.
- Behavior when the Developer NPC appears near the edge of the screen, starts a chase, and loses line of sight.
- A fair chance to notice and react to the threat before capture under the standard GDD rules.
- Preservation of the view cone, line of sight, detection time, and capture range unless a separate change has been approved.

**Acceptance Criteria**

- [ ] The camera follows the AI without jerks, incorrect bounds, or a zoom that obstructs the view.
- [ ] During ordinary movement between rooms, captures do not appear instantaneous and unexplained.
- [ ] NPC perception follows gameplay rules independently of whether it is inside the current camera viewport.
- [ ] The player receives clear detection feedback, as verified in play.
- [ ] Results are verified in a playable build, with regression coverage for confirmed defects where applicable.

### POL-02 — Safe AI Spawn Points

**Goal** — Prevent unfair instant capture after transitions between AI states.

**Checks**

- Initial exit from the Sandbox.
- Voluntary exit from a Mimic device.
- Forced exit from Mimic when time expires.
- Forced relocation from the Sandbox to a device or to the fallback exit point.
- Cases where the Developer NPC stands near the exit point or is inspecting a device.

**Acceptance Criteria**

- [ ] The AI spawns outside the collision of the NPC, walls, and other impassable objects.
- [ ] Point selection and conflict resolution are reproducible.
- [ ] Exiting a hiding place grants no permanent invulnerability and preserves targets the NPC knows about under the GDD rules.
- [ ] At least several NPC positions are checked, including risky boundary cases.
- [ ] New capture protection and balance changes require separate approval.

### POL-03 — Navigation and Routes With the Local Camera

**Goal** — Confirm that the limited view leaves exploration easy to navigate and the ending reachable.

**Checks**

- Access to all four rooms and interactive devices.
- At least two distinct routes back to the study if the current map provides them.
- AI and NPC movement through doorways, around furniture corners, and along navigation boundaries without getting stuck.
- Readable room transitions without the whole map in view.
- Physical reachability of the Sandbox from different parts of the house during Final Hunt.
- Playthroughs to regular and Perfect Win under the current approved rules.

**Acceptance Criteria**

- [ ] All required objects are accessible with the current controls and camera.
- [ ] The loop or alternate route works if the GDD specifies it.
- [ ] The player can return to the Sandbox from every room without relying on bugs or undocumented workarounds.
- [ ] Any unreachable or unfair situations have precise reproduction steps and are fixed within the approved mechanics.
- [ ] Automated and manual checks confirm there are no issues within the scope of the available tools.

### POL-04 — Web Smoke and Round Stability

**Goal** — Verify that the actual browser build works after the camera and interaction changes.

**Checks**

- Godot project import, automated tests, and Web export.
- Launching the Web build over HTTP, outside the `file://` protocol.
- Controls, interactions, Mimic, Sandbox, pause, Restart, music, and sound settings.
- Main round transitions, including all five outcome types when available tools allow them to be tested.
- Restarting a round without reloading the page.
- The browser console for errors, successful resource loading, and the absence of hangs.

**Acceptance Criteria**

- [ ] Import, applicable tests, and Web export complete without unexplained errors.
- [ ] The project owner or another actual tester verifies a browser launch and at least one full round.
- [ ] Checks find no launch or playthrough blockers.
- [ ] Checks unavailable in the agent environment are reported separately as `NOT TESTED`.
- [ ] The report includes the verified build path, version or revision, and check result.

## 5. P1 — Readability and Atmosphere

### POL-05 — Decorative Room Details

**Goal** — Make the house feel lived-in at the closer camera scale.

**Scope** — Small details appropriate to each room, such as books, mugs, papers, cables, shelves, boxes, and other non-interactive props. Preserve the existing pixel art style, emphasis on devices, and clear routes.

**Acceptance Criteria**

- [ ] Every room has small, recognizable details in a consistent style.
- [ ] Props leave the AI, NPC, Sandbox, hints, and interactive objects visible.
- [ ] Props introduce no unintended collision and leave navigation unchanged.
- [ ] The scene stays readable at the standard camera scale and in the Web build.

### POL-06 — Lightweight Device Animations

**Goal** — Let players recognize device states without repeatedly reading small text.

**Scope** — Brief, unobtrusive animations such as router blinking, server glow, TV interference, and sabotage feedback. States must match existing game logic.

**Acceptance Criteria**

- [ ] Animations distinguish relevant device states without giving false cues.
- [ ] Cues include shape, icons, or text where needed, so color alone is never required.
- [ ] Animation leaves sabotage triggers, suspicion, and NPC actions to gameplay logic.
- [ ] Checks find no noticeable Web performance regression.

### POL-07 — Developer NPC Expressions and Reactions

**Goal** — Make the Developer more expressive while preserving the FSM's gameplay decisions.

**Scope** — Visual reactions and short animations for existing anger levels and events, including surprise, annoyance, anger, detection, loss of the trail, and Berserk. Align the HUD portrait's expressions with those of the in-world character.

**Acceptance Criteria**

- [ ] Expressions match the NPC's current state and anger level.
- [ ] Animations leave detection, chase, and capture responsive and never block play.
- [ ] The presentation layer stays separate from FSM rules. It adds no state or reaction with a gameplay effect.
- [ ] Expressions resume or reset correctly on pause or restart, as applicable.

**Out of scope** — A new `Repair` mechanic that restores devices after sabotage. It is a separate game design change and requires approval.

### POL-08 — Anger Meter Readability

**Goal** — Make rising anger immediately readable while moving or sneaking.

**Scope** — Bright meter fill, threshold marks, transitions from Calm → Annoyed → Suspicious → Furious → Berserk, and brief feedback when anger increases and reaches 100%.

**Acceptance Criteria**

- [ ] Players can read the amount and tier of anger without stopping play.
- [ ] 0%, 100%, and 115% display correctly under the approved mechanics.
- [ ] The HUD keeps the global Session Timer hidden and gives no explicit text instruction to return to the Sandbox for the finale.
- [ ] HUD elements keep important gameplay areas visible at the base 960×540 size and supported scales.
- [ ] Changes are confined to presentation. Anger awards and round outcomes stay unchanged.

## 6. P2 — Optional Polish

### POL-09 — Lighting and Sandbox Glow

**Goal** — Give the scene a little more depth and make important objects stand out.

**Acceptance Criteria**

- [ ] The Sandbox glow helps players recognize the cell and its active state.
- [ ] Lighting keeps collision boundaries, hints, characters, and devices visible.
- [ ] The effect stays lightweight and requires no complex shaders.
- [ ] The Web build shows no substantial drop in smoothness.

### POL-10 — Short UI Transitions

**Goal** — Make brief appearances and dismissals consistent across panels, notifications, and results.

**Acceptance Criteria**

- [ ] Transitions leave Restart immediate and controls usable.
- [ ] Important messages and buttons are immediately available when gameplay requires them.
- [ ] Pausing or resuming leaves the UI responsive and keeps focus intact.

### POL-11 — Decorative Particles and Small Interactions

**Goal** — Make the rooms feel more alive without adding gameplay content.

**Acceptance Criteria**

- [ ] Effects are unobtrusive and keep detection, danger, and interaction cues legible.
- [ ] Avoid expensive particles, physics, or many separate nodes unless needed.
- [ ] The Web build remains responsive.

### POL-12 — Short Audio Reactions

**Goal** — Improve feedback for existing actions and expressions.

**Acceptance Criteria**

- [ ] Audio matches the devices and the Developer NPC's current state.
- [ ] Reactions are brief and unobtrusive, leaving critical warnings audible.
- [ ] Music/SFX settings work. Muting SFX leaves the NPC's gameplay hearing rules unchanged.
- [ ] Audio assets are original or approved for publication, with attribution preserved.

## 7. Iteration Order and Checkpoints

| Iteration | Tasks | Handoff to the Project Owner | Gate |
| --- | --- | --- | --- |
| POL-A — Stabilization | POL-01–POL-04 | Build, test report, defect list, and manual checklist | P0 has been checked, there are no blockers, and the project owner accepts the result |
| POL-B — Environment | POL-05–POL-06 | Updated gameplay scene, screenshots or a build | Props and animations are readable, navigation works, and the project owner accepts the result |
| POL-C — Character & HUD | POL-07–POL-08 | Build with NPC expressions and the updated meter | Behavior and UI have been checked, and the project owner accepts the result |
| POL-D — Optional | POL-09–POL-12 | Optional polished build | Only after stabilization and on explicit assignment |

Independent P1 tasks may run in parallel in separate branches or worktrees when agents are working on different scenes and resources. Integration always requires a shared smoke test.

After each accepted group, return to M5 in `docs/ROADMAP.md`. The M5 acceptance process still applies, with no additional required gate from this backlog.

## 8. Out of Scope

These ideas are outside this polish backlog and require approval as changes.

- A secret router sabotage that adds another 15% anger after reaching 100%, and related changes to earning `PERFECT_WIN`.
- Reallocating points among the Server, Smart Light, and other sabotages.
- A new `Repair` mechanic where the Developer restores devices after sabotage.
- New rooms, a new house map, inventory, additional NPCs, or a new type of AI agent.
- New detection, stealth, timer, state, or outcome rules without separate approval.
- Another full overhaul of the winter main menu without an identified defect.

If the project owner approves any of these ideas, first update the relevant specifications and create a separate development task. Keep the idea out of `POL-xx` unless it has been explicitly included.

## 9. Handoff and Reporting

### 9.1. Task Prompt for Agents

```text
Implement POL-01–POL-04 from docs/qa/POLISH_BACKLOG.md
under AGENTS.md and the current specifications.

Diagnose issues first, then fix confirmed defects
within the approved game rules.

Run the applicable checks. Prepare a browser build,
test results, and a manual checklist.

Leave POL-05–POL-12 for a later assignment.
Set the status to REVIEW.
```

### 9.2. Minimum Report

```markdown
## POL-xx — Title

**Status** — REVIEW / BLOCKED
**Revision/build** — <actual revision or path>

### Changes
- ...

### Checks
- Command or scenario — PASS / FAIL / NOT TESTED

### Manual Acceptance
- Reproduction steps and expected result

### Remaining Risks
- ...
```

### 9.3. Shared Definition of Done

- [ ] The task is complete within its approved scope.
- [ ] Changes to game rules, balance settings, or public contracts have approval.
- [ ] Applicable checks have passed and unavailable checks are explicitly reported.
- [ ] The change introduces no new blockers, and confirmed defects are documented and fixed.
- [ ] Visual or gameplay changes have a build or scene and manual testing steps.
- [ ] The project owner has performed acceptance and confirmed `DONE`. Update the task status only after that confirmation.
