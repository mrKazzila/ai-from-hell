# Gate M3 — technical matrix and manual playtest

[Original in Russian](GATE_M3_PLAYTEST.ru.md)

**Handoff status:** `REVIEW`. Gate M3 awaits acceptance. `DONE` has yet to be set and M4 has yet to start.

## Verified build

- Godot `4.7.2.stable.official.ed1daf0bf`, `Web` export preset, Compatibility renderer, threads disabled.
- Export output: `build/web/index.html` in a local ignored directory.
- Commands from the project root:

```bash
godot --headless --path . --editor --import
godot --headless --path . --script res://tests/runner.gd
mkdir -p build/web
godot --headless --path . --export-release Web build/web/index.html
python3 -m http.server 8000 --bind 127.0.0.1 --directory build/web
```

- Open `http://127.0.0.1:8000/` in a browser. Use HTTP and avoid `file://`.
- Smoke test completed in Chrome `159.0.8154.33`, at `http://127.0.0.1:60571/`, with a `960×453` canvas. The exported `index.html`, `index.js`, `index.wasm`, and `index.pck` all loaded with HTTP `200`.

## Technical verification matrix

| Area | Check | Result |
| --- | --- | --- |
| Five outcomes | `AI_WINS`, `PERFECT_WIN`, `AGENT_CAPTURED`, `EMERGENCY_CONTAINMENT`, and `SESSION_EXPIRED` in controlled runner scenarios | PASS |
| `PERFECT_WIN` | Temporary test configuration with eight actions, separate from the current Web catalog | PASS in the runner, unavailable in the temporary Web content |
| Event order | Deadline, capture, and victory priority per Architecture §11.3. Commit the result once | PASS in the runner |
| Sandbox | Initial escape, 30 s temporary shelter, final 5 s warning, 10 s cooldown, relocation, and preserved progress | PASS in the runner |
| Mimic | Suspicion, 50%/100% thresholds, decay, 15/3 s limits, warning, and 5 s Berserk limit with ×2 suspicion | PASS in the runner |
| Developer NPC | Detection, noise, Investigate/Inspect, inspection of an occupied device, Chase/Capture, and limits on location knowledge | PASS in the runner. Capture also occurred in Chrome |
| Final Hunt | Starts once at 100%, lasts 25 s, HUD without Session Timer or explicit return instructions, stricter Mimic limits in Berserk | PASS in the runner |
| Pause / Resume | Gameplay counters and NPC freeze in the runner. In Chrome, frames before and after the paused wait matched | PASS |
| Restart | New clean `Round`, starting Sandbox, `CALM`, and reset state, HUD, and timers | PASS in the runner and Chrome (`R`) |
| Web smoke: regular win | Escape the Sandbox after patrol begins, complete both sabotages, see `SANDBOX 25s`, re-enter the cell, reach `AI WINS` (`100%`, 2 sabotages, `31.5 s`), and restart into a clean round | PASS on a fresh Chrome export. `0` runtime exceptions and `0` console errors |
| Web smoke: initial run | Escape the Sandbox, get detected, reach `AGENT CAPTURED` in about `6.8 s`, restart, pause, and resume | PASS on an earlier Chrome export |
| Runner after fixes | `godot --headless --path . --script res://tests/runner.gd` | 74 tests, 962 checks, 0 failures |

The automated suite uses controlled time for `SESSION_EXPIRED` and simultaneous deadlines, without waiting a real 360 s. E2E-10 was checked for gameplay state and pause behavior. Opening `Audio Settings` belongs to M4 and remains outside this slice's coverage.

## Scenarios for the project owner's manual playtest

First export and serve the build with the commands above. After each result, use `Restart (R)`, or reload the page if the attempt gets stuck. Record the route, result, time, and any unclear visual or audio cues. Changes to rules or balance require agreement.

1. **Start and controls.** Confirm the round starts in the Sandbox, the hidden Session Timer stays off the HUD, `WASD`/arrow keys move AI, and `E` exits the cell. After exiting, the only objective should be `Enrage the Developer`.
2. **Sandbox and cooldown.** Return to the cell before 100%. Check the local 30 s countdown, the visual and audio cue for the final 5 s, voluntary exit, immediate re-entry lock, and re-entry after 10 s.
3. **Relocation and Mimic.** Enter the Sandbox again and wait 30 s. Check that AI automatically moves to an available device without changing anger or the outcome. Use `Space` to enter and leave. Check suspicion, the warning, safe exit at the limit, and the same device's 3-second cooldown.
4. **Developer and inspection.** Perform a noisy action at the `Test Device`, break line of sight, and observe Investigate/Inspect. Compare leaving Mimic before the inspection completes with staying inside. NPC capture must respect walls and AI's hidden position must remain unknown.
5. **Final Hunt and a regular win.** Two temporary actions reach 100%. Check that `SANDBOX 25s` and its icon appear once, return before the deadline, and reach `AI_WINS`. In a separate attempt, stay outside the Sandbox until Final Hunt expires and check for `EMERGENCY_CONTAINMENT`.
6. **Capture, pause, and restart.** Let the Developer catch AI while free or inside a device being inspected and confirm `AGENT CAPTURED`. During active play, press `Esc`, wait a few seconds, and resume with `Esc`/`Resume`. Press `R` on the result screen and confirm the starting values reset.
7. **Session Timer expiration (E2E-06).** Start a new round and stay in the starting Sandbox. Keep the tab active and leave the game unpaused. After 360 seconds of active time, check for `SESSION_EXPIRED`. The HUD must show no countdown. The runner uses controlled time.
8. **Perfect Win.** `PERFECT_WIN` is unavailable with the temporary Web catalog. Run the runner with the controlled eight-action configuration to test it while keeping the build's balance intact.

## Observations and limitations

- During the first Web smoke test, leaving the cell triggered `DETECTED!`. With AI motionless, the Developer caught it in about `6.8 s`. This was reported to the project owner for assessment of threat readability and early balance, without classifying it as a rules defect.
- In the winning run, waiting in the starting cell until the Developer began patrolling created an opening for both sabotages in succession. The icon, countdown, and cell pulse were visible. To re-enter, move close to the right edge of the cell and press `E`. Entry is still unavailable at the point where AI spawns after escape. The route shows victory is reachable with time to spare. The owner still needs to assess balance.
- The browser smoke test found two overlapping objective texts. Older HUD nodes duplicated in `round.tscn` alongside the `round_hud.tscn` component caused the overlap. The copies were removed. A new frame after leaving showed one current objective.
- The Web catalog still has one device and two 50% actions. A full Perfect Win and eight-action balance cannot be assessed on this build.
- The technical browser check covered only Chrome `159.0.8154.33`. Firefox, Safari, the published page, and the project owner's assessment of controls, readability, sound, and balance remain pending.
- Godot reports a case mismatch in the local `Application Support/Godot` path on macOS, and the runner reports RID/ObjectDB leaks on exit. The commands still exit with code `0`. These warnings were treated separately from verification of exported project resources.

**Project owner decision:** Manual playtest and Gate M3 acceptance are pending. The next milestone can be planned after the owner decides. M4 requires confirmation before it starts.
