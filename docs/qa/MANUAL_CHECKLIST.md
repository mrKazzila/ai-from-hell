# M5-01 — project owner manual checks

[Original in Russian](MANUAL_CHECKLIST.ru.md)

Status: DONE. All items below are NOT TESTED in this iteration. They require controls, visual, and audio assessment in a real browser. See [AC_MATRIX.md](AC_MATRIX.md) for automated coverage. This checklist covers functionality. M5-02 handles balance and alternate routes.

## Startup

From the project root:

```bash
python3 -m http.server 8015 --bind 127.0.0.1 --directory build/m5-01-web
```

Open <http://127.0.0.1:8015/>. Stop the server with Ctrl+C afterward. If the port is occupied, choose a free port and keep the same origin when checking settings. The export is in `build/m5-01-web/`. Serve `index.html` over HTTP. The server was not left running in this iteration.

Record the OS, browser and version, window size, date, and starting point `92abeaf` + QA diff. For every item record PASS/FAIL, actual time, result, and reproduction steps. Reloading the page does not exercise Restart.

## Menu, map, and presentation

1. Main Menu: Play, ?, Credits, Sound. Each dialog closes with its button or Esc without starting a round. Credits shows authorship, tools, and MIT. Play creates a round in the Sandbox.
2. Check WASD/arrow keys, E, hold E, Space, and Esc. Diagonal movement is no faster than straight movement. The closest eligible target is highlighted. Releasing E cancels sabotage and movement is blocked while performing it.
3. Visit all four rooms, walk the loop, and take the alternate route into the study. Check walls, furniture, open doors, Sandbox and five Mimic exit points, and that movement does not get stuck. The full map is visible at 960×540, 1280×720, and 1920×1080 with proportions preserved and no UI overlap.
4. Check readability of AI, the Developer, the Sandbox, eight effects, five anomalies, and safety/inspection/detection indicators without relying on color alone. First-round tips explain basic actions. The final goal stays out of the text. Goal recognition by a new player (AC-09.6) requires a participant who does not already know the solution. This checklist makes no assumption about their result.

## MVP §6 scenarios

| Scenario | Actions | Expected result |
| --- | --- | --- |
| E2E-01 | Seven actions without Ghost TV add up to 105%. Return voluntarily | AI WINS, fewer than eight completed, both deadlines still positive |
| E2E-02 | Complete 7/8 regular sabotages to reach 100%, then Router Dial Up and return. Repeat with 8/8 and Router | SECRET WIN at 7/8, PERFECT WIN at 8/8. 115%, Hunt does not restart |
| E2E-03 | Enter the field of view, then move behind a wall after detection | Chase, then search last known location. NPC does not follow hidden coordinates |
| E2E-04 | Let the Developer catch free AI. In a separate round, stay in Mimic through the inspection | Both produce AGENT CAPTURED. In a new round, exit before inspection ends to prevent capture in an empty device |
| E2E-05 | Reach 100% with Session time to spare. Stay out for 25 s | EMERGENCY CONTAINMENT, AI in Sandbox |
| E2E-06 | Stay in the starting cell for 360 s of active time. Repeat in the active phase | SESSION EXPIRED, distinct screen, hidden Session timer stays off HUD |
| E2E-07 | Enter the Sandbox before 100%, wait 30 s, exit Mimic, and immediately try to re-enter | Warning 5 s before the limit, relocation without anger change or location disclosure, same Mimic locked for 3 s, Sandbox for 10 s |
| E2E-08 | With 85% anger and time accumulated in Mimic, perform a +15% sabotage from inside | Berserk applies the 5 s limit immediately without resetting elapsed time. Suspicion ×2 |
| E2E-09 | Start Hunt shortly before the Session deadline. Attempt return before and after the closest deadline | Win only before both deadlines. Exact simultaneity is covered by automated round_timeouts |
| E2E-10 | Pause in temporary Sandbox/Mimic and during Final Hunt, wait, open Sound, close it, and Resume | Timers and suspicion freeze. Closing Sound leaves Pause open. Resume continues without resetting |
| E2E-11 | After each of the six outcomes, check Restart with button/R and separately Main Menu → Play | Clean anger/sabotages/suspicion/timers/search/positions, audio settings retained, no stale SFX |
| E2E-12 | Set SFX OFF and perform Brew Endless Coffee within 96 px outside NPC vision | Player hears no SFX and the NPC investigates the source. Compare with SFX ON |

## Additional boundaries

- Press E at the Sandbox as the NPC makes contact. Capture is expected before confirmed entry, while already-entered AI is protected. A deterministic step closed QA-02. Verify the input and result manually in the browser.
- Repeat each sabotage after completing it. Anger and the counter should stay the same. Server offers Drop the Database. Router Dial Up unlocks after 100%. The spent Work PC and other Mimic-capable devices remain hiding places.
- For relocation, check preserved suspicion, the Sandbox cooldown, and no automatic chase. The runner covers candidate selection exceptions, ties, and the no-candidate fallback without debug shortcuts in the release.
- 100% starts exactly 25 s once. 115% leaves the active Hunt running. Initial exit does not start the Sandbox cooldown, and final return ignores it.
- After the outcome, input, sabotages, and timers cannot change the result. Check all three wins and three losses for correct messages and statistics.

## Audio and Web runtime

1. Check autoplay before user input. Music should be available after clicking. Music OFF/SFX ON and the inverse apply independently and immediately from Main Menu and Pause.
2. Reload the page on the same origin. Settings persist when storage is available. Check Restart/Main Menu. Muting both channels leaves visual cues visible.
3. Listen for interaction, sabotage success, detection, Mimic enter/exit, Berserk, win/defeat, and shelter warnings. Music continues during pause, gameplay SFX freeze, and music does not double after restart.
4. Check DevTools for script/resource errors. After loading, disable network access and play a round and restart it. The game requires no backend. Save browser errors with exact reproduction steps.
5. Leave verification of the published itch.io build for M6. The browser matrix and release candidate remain outside this report's completed scope.


## Retest after investigating 6 FAIL results

- Web smoke — NOT TESTED: browser inventory returned `apps=[]`, `browsers=[]`, and `Sky Computer Use native pipe startup failed`. Import/export and headless preview do not cover browser smoke.
- Coffee Machine: complete Brew Endless Coffee within NPC hearing range (96 px) and beyond line of sight, then leave the source. The NPC should walk to the point in front of the Coffee Machine, inspect it, and restore it without tracking AI's new hidden position. Repair does not restore the one-time sabotage or reduce anger.
- Server and Robot Vacuum: let the NPC discover the malfunction or hear the sabotage. Confirm it reaches the inspection point without getting stuck and checks the device. Device and obstacle positions stayed the same.
- The camera stays stationary as AI moves. The whole map and Developer remain visible, with HUD clearance on the right. Walls and furniture still block NPC line of sight even though the player sees the full map.
- At the Sandbox, separately verify contact before entry confirmation (capture) and contact after confirmed entry (protected). Outcome order stayed the same.

## M5-03-FB-01 — Developer Ambient Activities

From the project root, run `python3 -m http.server 8041 --bind 127.0.0.1 --directory build/ambient-web` and open <http://127.0.0.1:8041/>. For comparison, use the same sabotage sequence and window size in the M5-04 build from `build/m5-04-web/`.

- To retest thought bubbles, serve from `build/thought-web/`. Wait for the first thought at Work PC, then follow the patrol. In a safe visible area, later thoughts appear after 12–20 s, remain for 2–3 s, and avoid the last five lines. At map edges the bubble should stay inside the play area. Check that it disappears on detection, Pause, and Final Hunt. See [specification and results](DEVELOPER_AMBIENT_ACTIVITIES.md).
- In two or three rounds at low anger, watch the Developer in the kitchen and living room. He walks to the device and pauses with a mug or note, and sometimes stops to think at a patrol point. He resumes the route afterward. Note line readability at normal zoom and smoothness on the target computer.
- During coffee and TV/music, enter the open field of view. After the usual detection delay, check Chase, the thought disappearing, and search after contact is lost. Separately make an audible noise while he is approaching.
- Sabotage an available device before the next approach. Until repair, it is excluded from ambient activities. Confirm anger is awarded once and the sabotage counter survives repair.
- During an NPC break, open Pause, wait, and resume. Raise anger to Suspicious and then to Final Hunt. Ambient breaks should stop as soon as Suspicious. In normal rounds this threshold comes before Hunt. The runner covers a direct transition into Berserk during an activity.
- Compare the timing and safety of approaches to Work PC, Coffee Machine, and TV with the baseline build. Record the browser, FPS, route, outcome, and observed sabotage opportunities. Subjective difficulty and smoothness remain for acceptance.
