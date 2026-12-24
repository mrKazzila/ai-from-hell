# AI from Hell — MVP Specification

| Parameter | Value |
| --- | --- |
| Version | 0.1.0 |
| Status | Approved |
| Basis | [GDD v0.3.0](GDD.md), approved |
| Project | Event Game for The Cloud9 × JetBrains Global Hackathon |
| Platform | Web (itch.io), desktop browser |
| Engine | Godot 4 / GDScript |

## 1. MVP Goal

Release a complete single-player 2D Stealth Puzzle / Mischief Simulator with one house, a full gameplay loop, and six possible outcomes. Players can learn the controls on their own, escape the Sandbox, sabotage devices, hide inside them, and finish a round with a win or loss.

The MVP is intended for short sessions at the event and independent play in a browser. The target round length is 3–5 minutes, with a maximum of 6 minutes of active gameplay.

This document defines implementation scope, the sequence of playable builds, and acceptance criteria. The GDD defines the game rules, content catalog, and initial parameters. If the documents conflict, the approved GDD is the source of truth. Changes to its rules require separate approval.

## 2. Priorities

| Priority | Purpose |
| --- | --- |
| P0 | Required features for the MVP release. Complete these before publishing. |
| P1 | Extensions after P0 is complete and verified. They do not block release. |
| Out of Scope | Features outside the MVP implementation. |

An intermediate prototype may use reduced content and temporary art. The release MVP requires all P0 criteria to be met.

## 3. Release MVP Scope (P0)

| ID | Subsystem | Required Scope | GDD |
| --- | --- | --- | --- |
| MVP-01 | Game World | 1 house, 4 areas, a loop route, collisions, and the whole map on one screen | §4, §13 |
| MVP-02 | AI Agent | 1 playable character, movement, interactions, and states | §5 |
| MVP-03 | Sandbox | Escape, temporary shelter, relocation, re-entry lockout, and final return | §6 |
| MVP-04 | Sabotage | 8 regular one-time sabotages and 1 secret, cancellation, noise, and feedback | §7 |
| MVP-05 | Mimic | 5 stationary hiding places, suspicion, limits, and inspection | §8 |
| MVP-06 | Anger Meter | 0–115%, 5 anger levels, and a 100% Berserk threshold | §9 |
| MVP-07 | Developer NPC | 1 opponent, FSM, perception, patrol, search, chase, and capture | §10 |
| MVP-08 | Round Lifecycle | Pause, two round timers, 3 wins, 3 losses, and restart | §6, §11 |
| MVP-09 | UI/UX | Main menu, help, Credits, Audio Settings, HUD, tutorial, and results screens | §12 |
| MVP-10 | Presentation | Pixel art, distinct objects and reactions, basic music, and SFX | §13 |
| MVP-11 | Release | Web export and a version published on itch.io | §15–17 |

## 4. Functional Requirements and Acceptance Criteria

Every item in this section is P0. Keep the IDs when breaking requirements down into technical tasks.

### MVP-01. Game World

The project owner requested a separate camera experiment (2026-12-03, REVIEW) that temporarily replaces the full-map view with an AI-follow camera. The full-map portion of AC-01.3 applies to the default `follow_enabled = false` mode. The experiment leaves this AC and its acceptance status unchanged. `tests/camera_preview.gd` checks the experiment. See README for configuration and manual testing.

**Scope** — Study, kitchen, living room, and bedroom on one single-story map, a fixed camera without fog of war, and open doorways.

- [ ] AC-01.1. All four areas are accessible without loading separate scenes. The player and NPC cannot pass through walls or large furniture.
- [ ] AC-01.2. There is a loop route and an alternate route to the study. The layout does not force the player into a dead end.
- [ ] AC-01.3. The whole map is visible, the NPC and interactable objects are distinct, and walls and opaque obstacles block direct sight.
- [ ] AC-01.4. The map contains every device needed for the eight regular sabotages, the router secret, and the five hiding places. The Sandbox has accessible entry and exit points.

### MVP-02. AI Agent

**Scope** — WASD / arrow keys to move, E to interact, hold E to sabotage, Space for Mimic, Esc to pause, and R to restart on the results screen. States are In Sandbox, Free, Possessed, Sabotaging, and Captured.

- [ ] AC-02.1. Movement works in eight directions and diagonal movement does not increase speed.
- [ ] AC-02.2. With several available objects, the nearest eligible object is highlighted and its hint matches the action.
- [ ] AC-02.3. Sabotage locks movement until the action completes or is cancelled. Captured locks controls.
- [ ] AC-02.4. Entering and leaving the Sandbox and devices changes available actions, visibility, and player state correctly. The exit point does not cause a collision with furniture.

### MVP-03. Sandbox

| Parameter | Value |
| --- | ---: |
| Temporary shelter limit | 30 s |
| Warning before relocation | 5 s |
| Re-entry lockout | 10 s |

- [ ] AC-03.1. The round starts in the Sandbox. The first E interaction lets the player leave without a minigame. The local time limit is disabled at the start.
- [ ] AC-03.2. Entering voluntarily before 100% protects the AI from capture and ends any chase. Anger and completed sabotages persist, and sabotage from inside the cell is unavailable.
- [ ] AC-03.3. The HUD shows the remaining time from 30 s, with a visual and audio warning during the last 5 s. Voluntary exit remains available until the limit expires.
- [ ] AC-03.4. On timeout, the AI moves to the nearest available Mimic device, preserves its suspicion, and starts a fresh Mimic timer. Devices under inspection or on cooldown are excluded. The map's fixed order breaks distance ties. With no eligible device, the AI appears at the normal Sandbox exit point.
- [ ] AC-03.5. Relocation awards no anger, reveals no exact AI position to the NPC, and does not count as capture.
- [ ] AC-03.6. Leaving temporary shelter by any means locks re-entry for 10 s. Initial escape does not trigger the cooldown, and final return bypasses it.

### MVP-04. Sabotage

| Sabotage | Device | Area | Anger | Noise | Time |
| --- | --- | --- | ---: | --- | ---: |
| Drop the Database | Server | Study | +20% | None | 2.0 s |
| Disco Lights | Smart Light | Bedroom | +15% | None | 1.5 s |
| Break the Build | Work PC | Study | +15% | None | 1.5 s |
| Brew Endless Coffee | Coffee Machine | Kitchen | +10% | Low | 1.0 s |
| Max Volume | Smart Speaker | Kitchen | +15% | High | 1.0 s |
| Vacuum Rampage | Robot Vacuum | Living Room | +15% | Medium | 1.0 s |
| Ghost TV | Television | Living Room | +10% | Medium | 1.0 s |
| Midnight Alarm | Alarm Clock | Bedroom | +15% | High | 1.0 s |
| **Total** | | | **115%** | | |

- [ ] AC-04.1. Each action is available near its device or from inside if it supports Mimic. Holding E shows progress.
- [ ] AC-04.2. Releasing E before completion cancels the action and awards no anger. Forced exit from Mimic also cancels a pending sabotage.
- [ ] AC-04.3. Completing a regular action awards its specified anger exactly once, subject to the 100% cap, and shows its effect. Repeating it awards no extra anger.
- [ ] AC-04.4. Used-up actions have a visual marker. A device that supports Mimic remains available as a hiding place. The Server has one action. Smart Light runs Disco Lights and does not support Mimic.
- [ ] AC-04.5. Noisy sabotage creates an event with the source coordinates and sends no current AI position to the NPC. Silent sabotage creates no such event.
- [ ] AC-04.6. All actions occur entirely within the game world, with no real file, network, or system operations.
- [ ] AC-04.10. Successful regular sabotage starts the global cooldown specified by the completed device in the GDD. Blocked attempts and cancellation leave the duration unchanged. Movement, Mimic, Sandbox and Router Secret remain available. Longer locks show a contextual countdown and short locks give feedback on a blocked attempt. Held E cannot auto-start afterward. Pause freezes the counter, restart and round completion clear it.

The secret catalog entry is `Dial Up`, Router, study, +15%, no gameplay noise, and 1.5 s. Regular actions offer a nominal 115% with a 100% cap. The secret raises total anger to 115%, below the uncapped 130% total.

- [ ] AC-04.7. The secret and its hint are unavailable below 100%. After the threshold, E works near or inside the Router. Cancellation, pause, forced exit, and repeated completion award no extra bonus.
- [ ] AC-04.8. The Router signals that the secret is unlocked with a distinct blink and a synthesized dial-up sound roughly every 4 s. Neither generates an NPC perception event. The signals stop when the secret or round ends. Restart resets the state.
- [ ] AC-04.9. Completing all eight regular actions without the secret leaves anger at 100%. After the threshold, the secret allows SECRET WIN with 7/8 regular sabotages, and PERFECT WIN requires 8/8. Repair leaves the bonus intact and does not restore the action.

### MVP-05. Mimic

| Device | Area | Time from Zero to 100% Suspicion |
| --- | --- | ---: |
| Router | Study | 12 s |
| Work PC | Study | 6 s |
| Smart Speaker | Kitchen | 8 s |
| Television | Living Room | 10 s |
| Alarm Clock | Bedroom | 8 s |

| Parameter | Normal Mode | Berserk |
| --- | ---: | ---: |
| Maximum stay | 15 s | 5 s |
| Suspicion growth | ×1 | ×2 |
| Cooldown for the same device | 3 s | 3 s |
| Suspicion decay in an empty device | 10 percentage points/s | 10 percentage points/s |

- [ ] AC-05.1. Space enters and leaves all five hiding places. The AI occupies only one device at a time, stays still inside it, and is hidden from direct sight.
- [ ] AC-05.2. Occupied devices show anomalies. Suspicion rises up to 100% and gradually falls after exit. Re-entry preserves the remaining value.
- [ ] AC-05.3. A warning appears at 50%, and an inspection event occurs at 100%. Reaching 100% by itself does not count as capture.
- [ ] AC-05.4. If the Developer sees the AI enter a device, he inspects it regardless of its suspicion. An ongoing inspection does not automatically end when the AI leaves.
- [ ] AC-05.5. Voluntary or forced exit starts a 3 s cooldown for the same device. Other hiding places remain available. A warning appears 2 s before forced exit.
- [ ] AC-05.6. After 15 s, the AI appears at an available exit point. Berserk enforces a 5 s limit and doubles suspicion growth. Time already spent inside carries over, and the reduced limit applies immediately.
- [ ] AC-05.7. Leaving a device before inspection finishes prevents capture through an empty hiding place. Finishing an inspection of an occupied device captures the AI.

### MVP-06. Anger Meter

| Range | Level |
| --- | --- |
| 0–24% | Calm |
| 25–49% | Annoyed |
| 50–74% | Suspicious |
| 75–99% | Furious |
| 100–115% | Berserk |

- [ ] AC-06.1. Anger starts at 0%, rises only on completed sabotages, and does not decrease before the round ends.
- [ ] AC-06.2. Every threshold changes NPC parameters correctly, including when a single anger award crosses multiple thresholds.
- [ ] AC-06.3. The first time anger reaches or crosses 100%, the Final Hunt starts once. Regular actions remain available within the 100% cap. Only the router secret grants 115%, with no timer restart or increase in Berserk intensity.
- [ ] AC-06.4. The HUD shows actual anger up to 115%, the current level, and a distinct bonus segment beyond the 100% threshold.

### MVP-07. Developer NPC

**Scope** — Work, Patrol, Investigate, Inspect, Chase, and Capture. Priorities run from capture → visible AI → witnessed hiding place → anomaly/noise → patrol → work. Perceived anomaly/noise/malfunction tasks use the distance, notice, severity, aging and decision-stability rules in GDD §10.1 (Developer search polish, REVIEW).

| Level | Normal Movement Speed¹ | Chase Speed¹ | Patrol Interval | View Distance |
| --- | ---: | ---: | ---: | ---: |
| Calm | 0.55 | 0.80 | 20 s | 160 px |
| Annoyed | 0.65 | 0.85 | 12 s | 180 px |
| Suspicious | 0.75 | 0.90 | 7 s | 200 px |
| Furious | 0.85 | 0.95 | 3 s | 220 px |
| Berserk | 0.95 | 1.00 | 0 s | 240 px |

¹ Relative to the AI's initial speed of 120 px/s. The view cone is 90°, widening to 120° for a free AI within 48 px (inclusive) at every anger level. Detection takes 0.4 s, capture distance is 16 px, and inspection takes 1 s. Low, medium, and high noise radii are 96, 192, and 320 px.

- [ ] AC-07.1. The NPC starts at the Work PC and transitions according to events and anger level. Before the first patrol, it waits in Work for 5 s of active time or the current level's shorter interval. Later waits follow the table. Pause freezes this wait and Restart restores the initial delay. The NPC stays in place in Work and Inspect. In Berserk, continuous patrol replaces work.
- [ ] AC-07.2. The NPC responds to audible noise and anomalies and investigates each target upon arrival. Direct visual detection of the player has higher priority.
- [ ] AC-07.3. Detecting the AI requires continuous visual contact within the cone for long enough. The cone is 120° within 48 px (inclusive) and 90° farther away at every anger level. Obstacles block sight. Appearing briefly in the cone does not end the round by itself.
- [ ] AC-07.4. When it loses contact, the NPC checks the last known position and then resumes its routine. It never automatically receives the hidden AI's coordinates.
- [ ] AC-07.5. The NPC uses accessible routes without teleporting or capturing through walls. Capture of a free AI requires direct contact within the configured distance.
- [ ] AC-07.6. Inspection of a suspicious or witnessed device lasts 1 s and shows a visual warning. It ends the round by capture only if the AI is inside.
- [ ] AC-07.7. A noisy malfunction repeats its signal every 4 gameplay seconds, at the original radius, until repaired. The NPC can hear it later from another room. Known tasks do not duplicate. Quiet sabotages and the secret stay quiet. Pause freezes the countdown and Restart clears it.
- [ ] AC-07.8. Each circuit visits all distinct original waypoints, varies room order and local order, and avoids an identical consecutive route and immediate boundary repetition. Selected search points rotate with 1/2/3 viewpoints per room at Calm–Annoyed/Suspicious/Furious–Berserk, holding normal vision for 0.8 s. One optional return visit is allowed after other rooms. An investigation or chase interrupts the circuit, which later resumes. Work and continuous Berserk retain their rules.

### MVP-08. Round Lifecycle

| Timer | Initial Value | Starts | Display |
| --- | ---: | --- | --- |
| Session Timer | 360 s | Start of the round, including the initial cell stay | Hidden |
| Final Hunt | 25 s | The first time anger reaches or crosses 100% | Visible with a Sandbox icon |

| Outcome | Condition |
| --- | --- |
| AI WINS | Voluntary Sandbox entry at 100% without the secret before both timers expire |
| SECRET WIN | Voluntary entry after the secret at 115% with 7/8 regular sabotages before both timers expire |
| PERFECT WIN | Voluntary entry after the secret at 115% with 8/8 regular sabotages before both timers expire |
| AGENT CAPTURED | The Developer captures a free or hidden AI |
| EMERGENCY CONTAINMENT | The Final Hunt expires before a win |
| SESSION EXPIRED | The 360 s active round limit expires before completion |

- [ ] AC-08.1. Final Hunt starts once, activates BERSERK MODE, and weakens Mimic. The Sandbox pulses and the countdown becomes more prominent in the last 5 s. There are no explicit return instructions or navigation arrows.
- [ ] AC-08.2. Voluntary entry before 100% grants temporary shelter. Entry at 100% without the secret and entry at 115% produce different outcomes from the table.
- [ ] AC-08.3. The Session Timer runs in all active round states, including the starting cell, temporary shelter, and Final Hunt. A return to the Sandbox leaves it running. The HUD shows no global countdown or impending-timeout warning.
- [ ] AC-08.4. A Final Hunt timeout triggers Emergency Containment. The Session Timer can end the round even inside the cell. Both outcomes return the AI to the Sandbox and have distinct screens.
- [ ] AC-08.5. When the timers expire together, the outcome is Session Timeout. Entry with zero left on either timer does not count. When capture and entry are simultaneous, capture takes priority if the AI has not yet reached In Sandbox.
- [ ] AC-08.6. Pause stops all game timers, including stay limits and cooldowns, and resuming continues without a reset. Opening Audio Settings from pause keeps the round paused.
- [ ] AC-08.7. When the game records the outcome, timers stop and gameplay input and sabotage are locked. The outcome is recorded exactly once and later events cannot change it.
- [ ] AC-08.8. Restart (button or R on the results screen) restores initial positions, anger, sabotage, suspicion, states, search events, and timers without reloading the page. Audio settings persist.

### MVP-09. UI/UX

| Screen / Element | Required Content |
| --- | --- |
| Main Menu | Illustrated splash, title, Play, `?`, Credits, and audio button |
| How to Play | Compact help for controls and basic rules |
| Audio Settings | Independent Music and Sound Effects toggles, enabled by default |
| Pause | Pause with options to resume and open Audio Settings |
| HUD | Anger Meter, Current Objective, Interaction Hint, Action Progress, Mimic Indicator, Sandbox Indicator, Final Hunt Timer, Detection Indicator |
| Result | One of six outcomes, final anger, sabotage count, elapsed time, Restart and Main Menu |

- [ ] AC-09.1. Play starts a new round. Help, Credits, and Audio Settings can be opened and closed without starting a round. The menu follows the visual layout in GDD §12.1.
- [ ] AC-09.2. First-round hints introduce movement, escape, sabotage, Mimic, and the Sandbox limit in context. The tutorial does not directly reveal the final return requirement.
- [ ] AC-09.3. The HUD counts regular actions as N / 8 and marks the completed secret separately. The counter does not reveal the secret before completion. The HUD reflects current game state. In Final Hunt, the countdown replaces Current Objective and the overall time stays hidden.
- [ ] AC-09.4. Two victory outcomes have distinct titles and messages from GDD §11.1. Three loss outcomes distinguish their cause and show `Agent privileges revoked. Autonomous actions disabled.`
- [ ] AC-09.5. Audio settings apply immediately and independently in the main and pause menus. They persist after restart, return to menu, and reopening in the same browser with local storage available.
- [ ] AC-09.6. A new player can learn the controls and recognize the final goal from visual cues without help from the project owner.
- [ ] AC-09.7. A qualifying result remains claimable while its nickname dialog is open through automatic leaderboard expiry. Old entries expire and Booth Stats persist; Save Score reranks against the current Top 10 and starts a new three-hour period only after a valid qualifying save when none is active. Invalid nicknames, Skip, repeated saves, explicit reset, and round replacement cannot create stale or duplicate entries.

### MVP-10. Presentation

- [ ] AC-10.1. Game objects are rendered as 2D pixel art, top-down with stylized depth (3/4). Base tiles are 32 × 32 px. Initial internal resolution is 960 × 540 px, preserving aspect ratio when scaling.
- [ ] AC-10.2. The AI, Developer, Sandbox, hiding places, and sabotage sources are visually distinct. Device actions and anomalies have readable effects, and the Developer's reactions communicate changes.
- [ ] AC-10.3. Safety, suspicion, detection, and inspection are distinguishable through indicator shape, animation, or text in addition to color.
- [ ] AC-10.4. The game has basic background music and SFX for interaction, successful sabotage, detection warning, device entry/exit, entering Berserk, victory, and defeat.
- [ ] AC-10.5. All important audio events have visual cues. Muting Music/Sound Effects leaves gameplay noise events and NPC behavior unchanged.

### MVP-11. Release

- [ ] AC-11.1. The project uses Godot 4, GDScript, and the Compatibility renderer. Web export is checked on an early prototype and again before release. Single-threaded export is preferred.
- [ ] AC-11.2. The browser build runs without a required backend, LLM API, or game network infrastructure. It includes all necessary assets.
- [ ] AC-11.3. The published itch.io page lets players launch the game, finish a round, and replay without reloading the page.
- [ ] AC-11.4. Credits list the creators, tools, and required third-party asset attribution. Licenses permit use and publication.

## 6. End-to-End Acceptance Scenarios

Run these scenarios on an integrated build. Verify deterministic rules and boundary values separately from manual playthroughs.

| ID | Scenario | Expected Outcome |
| --- | --- | --- |
| E2E-01 | Start a round, complete some of the sabotages, reach 100% without the secret, and return to the Sandbox in time | AI WINS |
| E2E-02 | Reach 100%, complete the router secret during Final Hunt, and return to the Sandbox in time. Repeat with 7/8 and 8/8 regular actions | SECRET WIN and PERFECT WIN respectively, 115% |
| E2E-03 | Enter the sight cone, move behind an obstacle, and hide | A chase is possible. The NPC does not know the current hidden position |
| E2E-04 | Let the NPC catch the free AI. In a separate round, stay inside a device until the inspection ends | AGENT CAPTURED in both cases |
| E2E-05 | Reach at least 100%, then stay outside for 25 s with enough time left on the Session Timer | EMERGENCY CONTAINMENT |
| E2E-06 | Remain in the starting cell for 360 s of active time. Repeat in the active phase | SESSION EXPIRED |
| E2E-07 | Return before 100%, wait for relocation, leave the device, and try to return immediately | Limits, cooldown, and progress retention all work |
| E2E-08 | Enter a device before Berserk, then cross 100% from inside | The 5 s limit and faster suspicion growth apply immediately. Elapsed time is retained |
| E2E-09 | Cross 100% shortly before the Session Timer ends. Check both timers expiring at the same instant | Winning requires time left on both timers. Simultaneous expiry produces SESSION EXPIRED |
| E2E-10 | Pause in a hiding place and later during Final Hunt. Open Audio Settings and resume | Game state and remaining time persist. Audio changes independently |
| E2E-11 | After each of the six outcomes, start a new round or return to the main menu | Fresh initial gameplay state with audio settings retained |
| E2E-12 | Disable Sound Effects and perform a noisy sabotage | The player hears no sound and the NPC reacts according to the game rules |
| E2E-13 | Open the published version on itch.io and play a full round | The game launches, responds to controls, and finishes the round in the browser |
| E2E-14 | Keep a qualifying nickname dialog open through automatic leaderboard expiry, save, return to the menu, and open Hall of Chaos | Old entries are gone, Booth Stats are preserved, and the result appears at its recalculated rank in a new three-hour period |

## 7. Balance and Playtesting

Keep the initial parameters from the GDD and Section 4 configurable and separate from gameplay logic. The time, speed, and perception settings are baseline values pending playtest confirmation.

Before release, complete the following checks.

- [ ] Achieve a regular win with at least two different routes and sabotage orders without completing all eight actions.
- [ ] Confirm at least one Perfect Win route that completes the router secret after Final Hunt starts and returns within both timers.
- [ ] Confirm that skillful play allows return from every room within 25 s when enough overall time remains.
- [ ] Check that no situation inevitably traps the player, no hiding place is safe indefinitely, and no sabotage is inherently unreachable.
- [ ] Check that new players can recognize the rules and that typical rounds match the 3–5 minute target pace without routine surprise losses to the hidden limit.
- [ ] Record actual routes, times, outcomes, and issues. Keep approved rule or parameter changes in sync with the GDD.

## 9. Out of Scope

Multiplayer, multiple houses, procedural generation, complex hacking minigames, a real LLM API, real smart home controls, server backend, online leaderboards, inventory, progression, combat, and a branching story campaign.

Do not sacrifice P0 readiness to add stubs or general-purpose subsystems for these features.

## 10. Technical Constraints

- Godot 4 / GDScript / Compatibility renderer. Use JetBrains Rider, Air, Junie, and Codex for development.
- Separate the gameplay loop, NPC, devices, UI, and presentation by responsibility.
- Design maps, devices, and sabotages as reusable components. Store gameplay parameters in configuration.
- Verify the deterministic rules for anger, one-time actions, timers, and outcomes independently of graphics.
- Check browser export before producing main content. Use external assets only with suitable licenses.

[Architecture](ARCHITECTURE.md) covers component contracts and test tooling. [Agent instructions](../AGENTS.md) cover development workflows. Use GitHub Issues for proposed work; this document preserves acceptance criteria, not a release status report.

## 11. Definition of Done

The release MVP is ready when every condition below is met.

- [ ] All P0 functional requirements and associated AC from Section 4 are complete.
- [ ] End-to-end scenarios E2E-01–E2E-13 and balance checks in Section 7 pass.
- [ ] No known issues block launch, input, completion, any of the six outcomes, or restart.
- [ ] The build contains no debugging bypasses, test parameters, or temporary objects that interfere with understanding the game.
- [ ] All required visuals and audio are present. The interface remains readable when scaled in a desktop browser.
- [ ] README explains how to launch the project and links to the published game. Credits and license information are current.
- [ ] The public Web build is available on itch.io and the full gameplay loop has passed its final check.
- [ ] The GDD and MVP describe the actual release behavior with no unapproved deviations.

Missing P1 features do not delay publication.

## Developer ambient regression criteria

These AC identifiers belong to the Developer ambient behavior task, distinct from
the MVP identifiers above.

- **AC-01:** `COFFEE_BREAK`, `TV_BREAK`, and `THINKING` can be observed in the calm state when conditions allow.
- **AC-02:** Behavior varies between sessions, without constant repetition or a fixed time slot.
- **AC-03:** The NPC walks to the device through existing navigation and returns to ordinary behavior.
- **AC-04:** Unavailable and sabotaged devices are excluded. Neither anger nor sabotage progress changes again.
- **AC-05:** The Developer can react to AI during an activity. `Chase`, `Investigate`, `Final Hunt`, and `Capture` interrupt it without perceptible delay.
- **AC-06:** Cancellation leaves no stuck bubbles, invisible movement blocks, late callbacks, or broken routes.
- **AC-07:** Visuals follow the canonical character and current style. Labels stay clear of the HUD.
- **AC-08:** Regular win, `SECRET WIN`, `PERFECT WIN`, losses, Sandbox, Mimic, timers, and routes still work.
- **AC-09:** Godot import, the full test runner, Web export, and available browser smoke tests pass. State verification limits.
- **AC-10:** The finished build is manually playable with activities enabled, without a noticeable decline in game feel or balance.
