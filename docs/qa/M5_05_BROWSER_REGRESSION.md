# M5-05 — Browser Compatibility and post-M5-04 regression

[Original in Russian](M5_05_BROWSER_REGRESSION.ru.md)

**REVIEW · 2026-12-08 · revision 71fb863 · macOS 27.2.1 · Godot 4.7.2.** Verified the local single-threaded Web release export. The game revision includes Developer Ambient Activities and Thought Bubbles. Logs, QA scenarios, and screenshots are in `build/m5-05-review/`, and the build is in `build/m5-05-web/`.

## Gameplay regression

| Check | Observed result |
|---|---|
| Import, full runner, release export | All three commands exited with code 0. The runner completed 115 groups and 3000 checks with 0 FAIL. The log contains the expected read error from a corrupted test ConfigFile and known local Godot directory case warnings. |
| Path to device and activity start | In two runs with fixed seeds, the Developer walked across the map to get coffee and watch TV. The screenshots capture Coffee at (761,154), TV at (599,384), and Thinking on patrol at (697,160). NPC movement and perception worked as expected. |
| Interruption and route | The runner confirmed AI detection during coffee and TV, cancellation on device malfunction, Inspect after an event, investigation of audible noise, Chase/Capture/Berserk priorities, and restoration of the next waypoint. Checks for corners, unreachable destinations, and the full route to Work passed. These runs showed no stalls. |
| Thoughts and warnings | Confirmed display during Work/Patrol, activity and Anger context, five-phrase history, screen bounds, device prompts taking priority, clearing on detection, and suppression during Chase and Final Hunt. |
| Sandbox, Mimic, Anger, and losses | The runner checked temporary shelter, exit and re-entry, suspicion, inspection, one-time scoring, deadlines, and outcome priority. It reached AGENT_CAPTURED, EMERGENCY_CONTAINMENT, and SESSION_EXPIRED, with round reset after each outcome. |

### Completion with the NPC active

Three separate automated playthroughs ran in the gameplay scene with seed 1. The test player waited for the Developer's ambient break, moved via InputMap along NavigationServer paths, held interaction at devices, and requested Sandbox entry through Round. The game determined positions, Anger, clocks, and outcomes. `--fixed-fps 10` accelerated headless playback while the project physics rate stayed at 60 Hz.

| Regular sabotages and Router | Result after returning |
|---|---|
| Smart Light → Alarm Clock → Television → Robot Vacuum → Smart Speaker → Coffee Machine → Server | AI WINS, 7/8, 100% |
| Same route, then Router | SECRET WIN, 7/8, 115% |
| Same route, then Work PC and Router | PERFECT WIN, 8/8, 115% |

The scenarios and logs are `pilot`, `secret`, and `perfect` in the run directory. To reproduce, for example, run `godot --headless --fixed-fps 10 --path . --script res://build/m5-05-review/perfect.gd`. These runs confirm routes are completable with the current NPC. Difficulty for a new player was not assessed separately. In the native pilot log, the engine reported an error reading the macOS system CA certificates. All three local sessions reached the expected result.

## Browser matrix

| Scenario | Chrome 159.0.8154.59 | Safari 27.2 | Firefox |
|---|---|---|---|
| Startup and rendering | PASS. The Godot console confirmed WebGL 2, and the menu and HUD rendered | PASS. The menu, map, and HUD rendered in a Safari window. No separate GL driver string was collected | NOT TESTED |
| Mouse, keyboard, and camera | PASS. Play, CANVAS focus, movement toward exit, Esc opens and closes Pause | PASS. Play, Esc, Resume, D and E. The camera follows after exit. Space activates Mimic in the Router | NOT TESTED |
| Thought Bubbles | PASS. A line was captured in a gameplay screenshot | No individual line confirmed | NOT TESTED |
| Audio after input | The WebAudio context changed from suspended to running, 44.1 kHz | Safari showed the audio playback indicator in the tab | NOT TESTED |
| Fullscreen from HUD | Retest in a regular browser window: PASS for standalone and an allowed iframe, with entry, button exit, and Escape. The original fullscreenerror did not recur. See WEB-01 below | Retest confirmed entry in standalone and iframe, button exit in standalone, and Escape exit. The cause of the original failure to switch remains unknown | NOT TESTED |
| Result with live counters | SESSION EXPIRED, 0%, 0 sabotages, 6:00.0. R opened a new Sandbox at 0/8 | AGENT CAPTURED, 0%, 0 sabotages, 1:04.5. R started a new round at 0/8 in the Sandbox | NOT TESTED |

Firefox was absent from the installed browsers. Safari WebDriver rejected the session because Allow Remote Automation was off. The main scenarios ran in a regular Safari window. Listening to Music/SFX and checking settings persistence after a browser reload remain on the manual checklist.

## Performance

Chrome headless, SwiftShader, 960×540. A 390-second observation logged 38 requestAnimationFrame rate averages over ten-second windows. Minimum 22.1, median 39.0, maximum 43.0 calls per second. The player stayed in the starting Sandbox while the Developer acted independently. The session reached the normal 6:00 deadline and restarted. Captures are saved as `deadline.png`, `result.png`, and `restart.png`. An active route with Chase and Final Hunt on a hardware GPU and extended measurements in Safari and Firefox remain for manual acceptance.

## WEB-01 — follow-up diagnosis and local fix (REVIEW)

**WEB-01 · P2 · Fullscreen button.** The initial automated Chrome run recorded mousedown/mouseup followed by fullscreenerror while document.fullscreenElement was empty (`input.log`, `headed.log`). In Safari the tab strip remained after the attempted click. These observations stand. The original conclusion that the game had a reliably reproducible defect was too strong.

### Findings

- `FullscreenButton.pressed` → `RoundHUD.fullscreen_requested` → `Round._on_hud_fullscreen_requested` → `DisplayServer.window_set_mode` is synchronous and uses no `await`, `call_deferred`, Timer, or request from `_process`. Godot 4.7.2, single-threaded Compatibility export, standard HTML shell, `canvas_resize_policy=2`. Export settings and global input handling stayed the same.
- Before the fix, regular Chrome 159.0.8154.59 and Safari 27.2 both entered and exited fullscreen from the HUD. Temporary diagnostics at entry to `Element.requestFullscreen` observed `navigator.userActivation.isActive=true`, `document.fullscreenEnabled=true`, then `fullscreenchange=true`. These observations do not establish that the old handler lost activation.
- The old Chrome fullscreenerror logs did not capture the rejected Promise name or message or the activation state at call time. The exact cause of the original Chrome denial remains unknown. The original Safari API call or rejection was never captured, so the two cases cannot be attributed to the same defect. Single-click delivery from the control tool was also unreliable on Play. That is a limitation of the test rather than a confirmed cause of WEB-01.
- [Godot's Web documentation](https://docs.godotengine.org/en/latest/tutorials/export/exporting_for_web.html) requires fullscreen to be requested from a user input event. A cross-origin iframe also requires permission from the host page. The game cannot override a host restriction.

### Change

`FullscreenButton` now uses `ACTION_MODE_BUTTON_PRESS`. The existing signal fires when the left button goes down. Releasing it does not toggle the mode again. This ties the request more directly to user input without establishing the cause of the earlier browser denial. The UI, window-mode handler, Camera2D, gameplay rules, and Round state were preserved.

Added a HUD input integration check and `tools/fullscreen_iframe.html` for repeatable cross-origin tests. The release pack excludes the fixture. The copy at `build/m5-05-web/frame.html` is for QA only. The `?deny` argument explicitly blocks fullscreen.

### Verification results

| Check | Result |
|---|---|
| New test on the old scene | RED: 1 group, 2 checks, 1 FAIL. The request did not fire on press. This reproduced the old signal timing, while the browser fullscreenerror remained unreproduced. |
| New test after the fix | PASS: 1 group, 2 checks. The request is synchronous, with no second request on release. |
| Full runner | PASS: 116 groups, 3003 checks, 0 FAIL, exit 0. See `fullscreen-runner.log`. |
| Godot import / Web export | PASS, exit 0. See `fullscreen-import.log` and `fullscreen-export.log`. The final clean export in `fullscreen-clean-export.log` had no ERROR. An intermediate `fullscreen-final-export.log` found JPEG CUA captures with incorrect PNG extensions. The extensions were corrected and the export repeated. The build contains no diagnostic HTML. |
| Chrome, regular window, standalone | Enters with one HUD press and exits from the button. The canvas expands to the screen and returns to size. Counters stay at 0%, 0/8, and the NPC keeps moving. |
| Chrome, cross-origin iframe with allowfullscreen | Entry, button exit, re-entry and Escape exit, Pause/Resume after exit, and player keyboard movement. HUD and map retain their proportions. |
| Chrome, iframe with fullscreen 'none' | Button presses register and fullscreen stays off. The game continues in the embedded window. Open standalone opens the menu in another tab where fullscreen works. |
| Safari, regular window, standalone | fullscreenchange events confirm entry, button exit, and Escape exit. Pressing again after exit re-enters fullscreen. An immediate AX snapshot can still show the previous window during transition. |
| Safari, cross-origin iframe with allowfullscreen | Entry and Escape exit confirmed, with correct scaling of HUD, map, and Thought Bubble. The clean final export also confirmed entry, button exit, Pause/Resume, and player movement. |
| Audio | Browsers continue to show a playback indicator after toggling. Music/SFX playback and brief pops or dropouts were not checked by ear. |
| Firefox | NOT TESTED: browser absent. |

Captures in `build/m5-05-review/`: `chrome-fullscreen-fixed.jpg`, `safari-fullscreen-fixed.jpg` (iframe), `chrome-fullscreen-standalone.jpg`, `safari-fullscreen-standalone.jpg`, `chrome-fullscreen-denied.jpg`, and `safari-fullscreen-clean-exit.jpg`. The diagnostic exported HTML temporarily logged mousedown, activation, Promise rejection, and fullscreenchange without touching the game source. The final export excludes the diagnostic layer.

Import, runner, and export showed no new game code errors. Local Godot directory case warnings and the expected negative-test ConfigFile parse error remain. A full active playtest and listening assessment are still pending. WEB-01 remains in **REVIEW**. Current successful transitions are confirmed, the historical cause remains unknown, and closing the defect requires owner acceptance.

### Embedding and fallback

The host page must allow fullscreen for the iframe (`allow="fullscreen" allowfullscreen`) and permit it in its Permissions Policy. If blocked, continue in the embedded canvas. The host can offer an Open standalone link, as demonstrated in the QA fixture. A new tab starts a new game instance without transferring the current round. The release UI adds neither a separate button nor automatic tab opening.

To reproduce, copy `tools/fullscreen_iframe.html` beside the export as `frame.html` and start the HTTP server from the next section. Check `/`, `/frame.html`, and `/frame.html?deny`. In each allowed case, verify Play → Fullscreen → button exit → re-entry → Escape → Pause/Resume → movement between rooms. Repeat the allowed iframe case on the target host and verify focus and audio. If the old failure recurs, capture the rejection message, `userActivation.isActive`, `fullscreenEnabled`, the parent page URL, and its permissions policy at the time of the request.

## Manual acceptance

1. From the project root, run `python3 -m http.server 8045 --bind 127.0.0.1 --directory build/m5-05-web` and open <http://127.0.0.1:8045/>. Record browser, OS version, resolution, and scaling. Start with Firefox and repeat the open items in Safari and Chrome.
2. Press Play, listen for audio, change Music/SFX, reload the page, and open settings. Check input after focus changes, Pause/Resume, Fullscreen, and exit with Esc.
3. Approach the right-side Sandbox door, press E, move between rooms, and enter and leave Mimic. At normal zoom and after resizing the window, check HUD bounds, the DEV direction, a patrol thought, and the thought disappearing on alert.
4. Play the routes in the table through voluntary return. Check the matching art and actual Anger, Sabotages, and Time. Check capture, Hunt deadline expiration, and Session Timer expiration. From every result, check Play Again/R and Main Menu.
5. Play a full active round on the target computer. Record rendering stalls, audio, input responsiveness, and the state after restart, especially during Chase, Final Hunt, and the result transition.
