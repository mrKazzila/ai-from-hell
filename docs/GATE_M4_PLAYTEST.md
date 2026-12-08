# M4-08 — Gate M4 technical verification

[Original in Russian](GATE_M4_PLAYTEST.ru.md)

**PERFECT WIN extension, 2026-12-03: REVIEW.** The historical results below cover the earlier mechanic. Use the updated checklist and DEVLOG entry DEV-039 for the new rule. Previous PASS results do not cover the Router secret.

**Date:** 2026-12-02. **Status:** REVIEW. The project owner decides whether to accept the Gate. **Revision:** `03124f8` on `main`. This report is an uncommitted change.

## Results

| Area | Check | Result |
| --- | --- | --- |
| Godot | `godot --version` | PASS: `4.7.2.stable.official.ed1daf0bf` |
| Import | `godot --headless --path . --editor --import` | PASS: exit 0. The sandbox blocked writes to user editor settings. Project files imported. |
| Unit and integration | `godot --headless --path . --script res://tests/runner.gd` | PASS with writes to `user://` enabled: 88 tests, 1465 checks, `failures=0`. The first run inside the filesystem sandbox had 10 audio settings save failures and 1463 checks. The rerun outside the sandbox passed. A corrupted-file test triggered the `ConfigFile parse error` message. |
| Release catalog | Runner checks for M4 content catalog and sabotage execution, plus `house.tscn` | PASS: eight actions add up to 115%, five Mimic devices, balance from `game/config/default_balance.tres`. Test definitions are in `tests/fixtures/`. `Round` loads `House` with gameplay Resources. |
| Web export | `godot --headless --path . --export-release Web build/web/index.html` | PASS: exit 0. Created HTML, JS, PCK, and WASM with the Web preset and threads disabled. |
| Browser | Chrome, `http://127.0.0.1:8765/` | PASS for startup. Main Menu is visible, Play creates a Round with map, HUD, and tutorial, and Esc opens Pause. No full browser playthrough was performed. |

The automated runner covers geometry and the probe route, NPC logic, all sabotages, hiding places, anger levels, timers, five outcomes, UI, audio settings, pause, and restart. It places AI next to devices and uses controlled time. Real-player completion of the regular and Perfect Win routes on release settings still needs a playthrough. The Perfect Win test uses a controlled test catalog. A separate check verifies that all eight real actions add up to 115% and each awards anger once.

## Manual acceptance checklist

- [ ] Serve `build/web/index.html` over HTTP. Check Play, `?`, Credits, and SOUND in Main Menu. Turn off Music and SFX separately in settings and check that they stay off after reload.
- [ ] Press Play. Four areas, nine labeled objects, the Sandbox, AI, and the Developer should be visible. Walk both paths out of the study. The NPC must navigate around walls and furniture, avoid teleporting, and respect obstacles during capture.
- [ ] Use E at the Sandbox exit. Check WASD/arrow keys, closest-target highlight, tutorial, and HUD. The hidden Session Timer and explicit final-return instructions should be absent.
- [ ] Complete `Drop the Database`, `Disco Lights`, `Break the Build`, `Brew Endless Coffee`, `Max Volume`, `Vacuum Rampage`, `Ghost TV`, and `Midnight Alarm`. Verify that the regular actions have 115% potential and a 100% effective cap, that effects are distinct, that holding E can be canceled, that points cannot be earned twice, and that the NPC investigates noisy actions.
- [ ] Use Space to enter and leave Router, Work PC, Smart Speaker, Television, and Alarm Clock. Check anomalies, suspicion, inspection, forced exit after 15 s, and re-entry after 3 s. Check the 5 s limit in Berserk.
- [ ] Return to the Sandbox before 100% and check 30 s of temporary shelter, the 5 s warning, relocation or safe exit, and 10 s cooldown. Pause must stop all gameplay counters.
- [ ] Increase anger through Calm, Annoyed, Suspicious, Furious, and Berserk. At 100%, a single 25 s Final Hunt should start. The Router secret raises anger to 115% without restarting it.
- [ ] Reach a regular win at 100% without the secret and Perfect Win at 115% after Dial Up, including a route without all eight regular actions. Return to the Sandbox before both deadlines.
- [ ] Separately reach `AGENT_CAPTURED`, `EMERGENCY_CONTAINMENT`, and `SESSION_EXPIRED`. Across all five outcomes, check distinct screens, statistics, Restart into a clean round, and Main Menu.
- [ ] Open Audio Settings in Pause, close it back into Pause, and resume. Confirm muted SFX have no effect on NPC responses to noise.

## Limitations and Gate M4

- The rerun left no known reproducible P0 defects. The brief browser input did not confirm using E to exit the starting Sandbox. The manual checklist covers the exit cue and player movement. Manual routes, readability, sound, and five browser outcomes remain outside this smoke test's confirmed coverage.
- The “all P0 subsystems, 8 sabotages and 5 hiding places” criterion is technically ready for acceptance.
- The “regular and Perfect Win on release settings” criterion requires two manual playthroughs.
- The “five distinct outcomes and restart” criterion has runner coverage and requires browser acceptance.
- The “menu, tutorial, HUD, graphics, sound, settings, no backend” criterion has build, runner, and startup smoke coverage. The project owner still needs to assess visuals and audio.
- The project owner decides whether to freeze features and move the defects to M5. M5 has yet to start. Gate M4 remains pending acceptance.

- [ ] Before 100%, the Router only offers Space. Afterward, check the distinctive blink and dial-up sound. Muting must leave the visual cue visible and NPC behavior unchanged.
- [ ] Check that the secret is available nearby and from Mimic. Cancellation, pause, repair, and retry must not award the bonus twice. On completion, the cue stops and the HUD shows a distinct icon. Restart clears it.
