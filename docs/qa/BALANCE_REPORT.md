# M5-02 — Game Balance

[Original in Russian](BALANCE_REPORT.ru.md)

**Status:** REVIEW, 2026-12-04. Based on `main` / `f633671` and an uncommitted M5-02 verification pass. Balance values and gameplay rules are unchanged. The current project state includes POL-A–POL-D. Manual playthroughs by the owner remain pending, so enjoyment, fairness, and the absence of all dead ends remain unverified.

## Actual configuration

- The working catalog has eight regular sabotages with 115% potential and a 100% cap, plus the hidden `Dial Up` action at the Router after the threshold. The secret is implemented and verified in the scene.
- AI moves at 120 px/s. Anger at 0/25/50/75/100 activates Calm/Annoyed/Suspicious/Furious/Berserk. NPC walking speed relative to AI is 0.55/0.65/0.75/0.85/0.95 and chase speed is 0.8/0.85/0.9/0.95/1.0. Vision range is 160/180/200/220/240 px and the patrol wait is 20/12/7/3/0 s. The vision angle is 90°, detection takes 0.4 s, and capture range is 16 px in every profile. In Berserk the NPC's chase speed matches AI's speed, leaving no margin for player error.
- Session lasts 360 s from round start, Final Hunt 25 s, temporary Sandbox 30 s with a 10 s cooldown, and Mimic 15 s or 5 s in Berserk with a 3 s re-entry cooldown. The follow camera is enabled (`experimental_camera.tres`). The DEV indicator points to the offscreen NPC. NPC perception is independent of the camera.

## Manual playtest routes

From the repository root, run `python3 -m http.server 8030 --bind 127.0.0.1 --directory build/m5-02-web` and open `http://127.0.0.1:8030/`. Enter through Play. Use WASD/arrow keys to move, hold E to sabotage, Space for Mimic, and Esc to pause. Restart creates a new round after each result. Record times and reasons for failure using an external timer. The hidden Session Timer must remain absent from the HUD.

| Scenario | Sequence after escaping the Sandbox | Expected result |
| --- | --- | --- |
| Regular A, through the kitchen and living room | Work PC 15 → Smart Speaker 15 → Robot Vacuum 15 → Alarm Clock 15 → Coffee Machine 10 → Television 10 → Server 20 | 80% before Server and 100% with 25 s afterward. Enter the Sandbox with E. `AI_WINS`, 7/8. Confirm noisy actions send the NPC toward their source rather than AI's current location. |
| Regular B, through the bedroom | Work PC 15 → Smart Light 15 → Alarm Clock 15 → Robot Vacuum 15 → Smart Speaker 15 → Coffee Machine 10 → Server 20 | 85% before Server and 100% afterward. Enter the Sandbox. `AI_WINS`, 7/8. This route uses a different set and order of actions, with a different mix of quiet and noisy ones. |
| PERFECT WIN | Either route above. After Server, approach the Router and hold E for `Dial Up` for 1.5 s, then return to the Sandbox | 115%, separate secret badge, `PERFECT_WIN`. Final Hunt neither restarts nor extends. Leave the eighth regular sabotage undone. |
| Return from distant rooms | In a separate attempt, take anger to 80–95%, leave the last sabotage in Kitchen, Living Room, or Bedroom, start Final Hunt there, and immediately return to Study | Reach the Sandbox within 25 s from each room without a collision. Repeat with the NPC on the path to check the loop detour through an adjacent room and confirm the route is not inevitably blocked. |

To assess exploration, check doorway readability, object labels, and the NPC's position or DEV indicator when entering Study, Kitchen, Living Room, and Bedroom on each route. Hide in Work PC, Speaker, TV, Alarm Clock, and Router several times. Note the benefit of hiding, suspicion warnings, exit, and the 3-second cooldown. At 100%, check that an ongoing Mimic reduces to the 5 s limit. Assess whether you can deliberately break line of sight behind a wall, evade the NPC via a loop, and recover from a wrong turn. Separately, leave AI in the starting cell for 360 s and confirm `SESSION_EXPIRED`. Repeat with active movement and a pause.

**Record for each attempt:** Scenario, win/loss, time to 100%, Final Hunt time left on entry, Mimic devices used, where the NPC detected AI, where a route or cue was unclear, and any dead end. Use normal play without teleportation, resource edits, or test scenes. If a route fails, record the exact sequence and failure time/location for M5-04.

## Automated results and limitations

| Check | Result |
| --- | --- |
| Import `godot --headless --path . --editor --import` | PASS, exit 0. |
| `runner.gd -- M5-02` | PASS: 1 test, 33 checks. Checked release 360/25 s timers, the active follow camera, real action IDs and points for two routes, Final Hunt starting only on the last action, the secret, and a navigation path from four rooms. Travel time estimates from the navigation mesh: Study 0.33 s, Kitchen 4.55 s, Living Room 4.61 s, Bedroom 2.67 s. These estimates use an ideal route without stops, interaction, or NPC interference and do not establish that it wins. |
| `runner.gd -- secret` | PASS: 2 tests, 43 checks. Checked Router unlock, cancellation/completion, pause, deadlines, and `PERFECT_WIN` in a controlled scenario. |
| `runner.gd -- anger selects` / `developer perception` | PASS: 67 / 18 checks. Profiles, thresholds, line of sight, and loss of contact. |
| `runner.gd -- Mimic enforces` / `round deadlines` / `M5 Final Hunt pause` | PASS: 19 / 26 / 7 checks. Mimic limits, deadline priorities, and pause. |
| `runner.gd -- graybox ring routes` | PASS: 10 checks of passages and blocking walls. |
| `godot --headless --path . --export-release Web build/m5-02-web/index.html` | PASS, exit 0. The new build has yet to run in a browser. |

Headless checks use real scenes and Resources. Full human playthroughs with the active NPC remain outside their coverage. The full runner, manual playtest, browser smoke, and cross-browser checks were not run in this iteration. Godot warned about the case of the local editor settings and export template paths. Export completed successfully.

## Proposed decisions after playtesting

No numeric changes are proposed yet. There are no reproducible balance failures so far. If a patrolling Berserk consistently prevents returning from distant rooms, first record the obstruction and the NPC route, then consider the passage geometry or the starting point of the final sabotage. Consider changing the 25 s only after several actual attempts. If 360 s expires during normal exploration before 100%, record the delays by room and their causes before deciding on the timer. Separately, check whether the permanent DEV marker makes the NPC too predictable. These decisions require the project owner's approval and belong to M5-04. M5-03 has yet to start.
