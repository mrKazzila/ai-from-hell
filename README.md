# ai-from-hell
Event Game for The Cloud9 × JetBrains Global Hackathon.

[Original in Russian](README.ru.md)

## Project documentation

English is the primary language for project documentation. Russian originals are kept alongside the English files with the `.ru.md` suffix.

- [Game Design](docs/GDD.md) and [MVP Specification](docs/MVP.md)
- [Technical Architecture](docs/ARCHITECTURE.md) and [Development Roadmap](docs/ROADMAP.md)
- [Development Log](docs/DEVLOG.md) and [Release Checklist](docs/release/RELEASE_CHECKLIST.md)

## Engine and export templates

- Use standard Godot 4.7.2 stable without .NET (`4.7.2.stable.official.ed1daf0bf`).
- Use the matching export templates, `4.7.2.stable`.
- Install the standard build from the [official Godot 4.7.2 archive](https://godotengine.org/download/archive/4.7.2-stable/) and the matching templates. In the editor, use `Editor → Manage Export Templates → Download and Install`.

## Open and import the project

Run these commands from the repository root:

```bash
godot --version
godot --editor --path .
godot --headless --path . --editor --import
```

Check that `godot --version` matches the pinned Godot 4.7.2 stable release. Import the project before running headless tests for the first time so Godot can register the script classes.

## Run and test the game

```bash
# Launch the App startup scene
godot --path .

# Headless tests for controls, interactions, geometry, and physics
godot --headless --path . --script res://tests/runner.gd
```

To run only the audio checks:

```bash
godot --headless --path . --script res://tests/runner.gd -- audio
```

The argument after `--` filters test group names case-insensitively. If no groups match, the runner exits with a nonzero status. Test instances of App use their own ConfigFile and leave the user's `settings.cfg` untouched.

The runner prints the `actual` and `expected` values for each check, prints a summary, and exits with a nonzero status if a check fails.

### Check the shared UI

```bash
# Check loading and bounds for all menus, six result screens, and the HUD at three resolutions
godot --headless --path . --script res://tests/ui_preview.gd
# Capture the same scenes as PNG screenshots (requires a graphical session)
godot --path . --script res://tests/ui_preview.gd -- --capture
```

Screenshots go to `build/ui_review/` at 960×540, 1280×720, and 1920×1080.
The shared theme is `game/ui/theme/menu_theme.tres`. Compact HUD variants preserve its layout.
The Web export excludes the preview, which leaves audio settings untouched.

### POL-D — Optional Polish (POL-09–12, accepted)

The Sandbox glow follows the state of the cell. Four small patches of light and 12 dust particles render beneath room objects and update at up to 12 Hz. Panel and notification transitions take 0.14 s. Closing a panel restores input and focus immediately, leaving only a fading, non-interactive border. Restart proceeds immediately. Two original 0.32 s synthesized NPC reactions play through SFX, with rate limiting and priority for mandatory alerts. The FSM, balance, collisions, and navigation were unchanged.

```bash
godot --headless --path . --script res://tests/runner.gd -- POL-D
mkdir -p build/pol-d-review build/pol-d-web
# Capture screenshots and compare the cost of the two new world effects with each toggled on and off
godot --path . --disable-vsync --max-fps 120 --script res://tools/polish_preview.gd -- --capture
godot --headless --path . --export-release Web build/pol-d-web/index.html
python3 -m http.server 8028 --bind 127.0.0.1 --directory build/pol-d-web
```

The build is in `build/pol-d-web/`, with screenshots and logs in `build/pol-d-review/`. The existing `tools/` filter excludes the preview from Web exports. Screenshots show staged states. The [DEVLOG](docs/DEVLOG.md) entry for POL-D records the results, limitations, and manual scenario. The project owner accepted POL-B/POL-C and POL-D on 2026-12-04. Gate M5 awaits separate acceptance.

To keep a new capture separate from accepted review screenshots, pass `--output-dir=res://build/<review-name>/` after `--capture`. Without this option, the preview keeps using `build/pol-d-review/`.

```bash
godot --path . --disable-vsync --max-fps 120 --script res://tools/polish_preview.gd -- --capture --output-dir=res://build/pol-winter-review/
```

### POL-C — Character & HUD (POL-07/08, accepted)

The in-world NPC and portrait share facial expressions. The Developer reacts briefly to detection, losing the trail, sabotage, a level increase, and Berserk. The color-coded meter shows thresholds and a separate bonus segment. [Report and manual checklist](docs/qa/POL_C_CHARACTER_HUD_REVIEW.md).

```bash
godot --headless --path . --script res://tests/runner.gd -- POL-C
godot --path . --script res://tests/ui_preview.gd -- --character --capture
godot --headless --path . --export-release Web build/pol-c-character-web/index.html
python3 -m http.server 8027 --bind 127.0.0.1 --directory build/pol-c-character-web
```

Screenshots of six anger values and six reactions at three resolutions are in `build/pol-c-character-review/screenshots/`. These are presentation previews using staged states. The `developer_reference_960x540.png` sheet shows all 35 HUD level/expression combinations. The [canonical Developer design](assets/sprites/developer_reference.md) specifies the orange hoodie for gameplay, HUD, and result artwork.

### POL-C — Result screens (REVIEW)

The six variants share a card with large AI and Developer illustrations in the main menu's style, distinct expressions, the approved GDD messages, and actual `RoundResult` statistics. `Play Again` receives keyboard focus immediately. Players can use R, Tab or the arrow keys, Enter, and the mouse. Gold, a crown, and a secret-completed indicator mark PERFECT WIN. The illustrations are static and add no button delays or per-frame effects.

```bash
# Results only: check loading and bounds at three resolutions
godot --headless --path . --script res://tests/ui_preview.gd -- --results
# Capture six outcomes at three resolutions
godot --path . --script res://tests/ui_preview.gd -- --results --capture
# Check result presentation and the actual Restart / Main Menu flows
godot --headless --path . --script res://tests/runner.gd -- result
godot --headless --path . --script res://tests/runner.gd -- 'M5 restart'
# Build for REVIEW
mkdir -p build/pol-c-web
godot --headless --path . --export-release Web build/pol-c-web/index.html
python3 -m http.server 8026 --bind 127.0.0.1 --directory build/pol-c-web
```

Screenshots go to `build/secret-perfect-review/screenshots/result_<outcome>_<width>x<height>.png`. The preview uses staged values. In normal play, the statistics come exclusively from the final result and the Session Timer stays hidden in the HUD. [Report, acceptance scenario, and file list](docs/qa/POL_C_RESULTS_REVIEW.md) · [Artwork provenance and prompts](assets/ui/result_art.md).

### Main Menu — Winter key art (REVIEW)

The artwork pits a large AI against the Developer, with sabotage in a warm interior and a cold, snowy foreground. `assets/ui/main_menu_hero.webp` is 1280×720. The title, tagline, Play, `?`, Credits, Sound, and dialogs remain native Godot Controls. [Artwork provenance and license](assets/ui/LICENSES.md) · [Key art and prompt](assets/ui/main_menu_hero_art.md).

In `game/ui/main_menu/main_menu.tscn`:

- Set `WinterDecor.snowfall_enabled = false` or `winter_enabled = false` to stop animated snow. The snowy roof and winter artwork remain visible.
- Set `KeyArtEffects.animation_enabled = false` to disable monitor flicker, LEDs, and moving digital sparks.

The properties are available in the Inspector and at runtime. Rebuild the Web export after editing the scene. Disable both effects for a fully static menu. The previous SVGs remain available as source assets and are no longer loaded by the menu.

Snow uses 64 fixed positions and 1–3 px squares. Sabotage effects use five sparks, a scan line, and small highlights. Each of the two decorative Controls updates up to 30 times per second, with no physics, individual particle nodes, shaders, or gameplay timers. The snow mask protects the interior and title, with the UI drawn on top. Updates stop when the menu is hidden. Play frees the effects with the menu. Reduce the density via `FLAKE_COUNT` in `winter_decor.gd`.

```bash
# Test only the main menu and its transitions
godot --headless --path . --script res://tests/runner.gd -- 'Main Menu'
# Export a separate Web build for review of the new key art
mkdir -p build/hero-web
godot --headless --path . --export-release Web build/hero-web/index.html
python3 -m http.server 8018 --bind 127.0.0.1 --directory build/hero-web
```

Menu screenshots are in `build/hero-review/menu_960x540.png` and `menu_1920x1080.png`. For acceptance, open `http://127.0.0.1:8018/`, check that the characters and Play are easy to see, open all three dialogs, then use Play → Esc → Main Menu. This iteration did not run the automated runner or checks of other screens.

### Current gameplay slice M4-02–M4-07 (REVIEW, owner playtest pending)

- Eight standard sabotages are available: Server (`Drop the Database`), Work PC (`Break the Build`), Coffee Machine (`Brew Endless Coffee`), Smart Speaker (`Max Volume`), Robot Vacuum (`Vacuum Rampage`), Television (`Ghost TV`), Alarm Clock (`Midnight Alarm`), and Smart Light (`Disco Lights`). They have a combined potential of 115% with an actual anger cap of 100%. After reaching the threshold, the Router unlocks the one-time `Dial Up` (+15%, 1.5 s), available from nearby or inside Mimic.
- Each action has a distinct effect. The Router serves only as a Mimic device below 100%. It then shows three pulsing arcs and plays an original synthesized dial-up sound about every 4 s. The clue creates no in-game noise for the NPC and stops when the secret or round ends. The HUD counts standard actions as N / 8 and marks the completed secret separately.
- Five stationary devices support Mimic: Router (12 s), Work PC (6 s), Smart Speaker (8 s), Television (10 s), and Alarm Clock (8 s). Each has a distinct visual cue. The Robot Vacuum and Smart Light cannot serve as hiding places.
- Sandbox, Mimic rules, Anger Meter, Final Hunt, the Developer's noise perception, inspections, results, pause, and Restart are preserved. Temporary actions worth 50% each exist only in `tests/fixtures/` and are excluded from the gameplay catalog.
- M4-04 gives the four rooms original pixel art. Props and characters use `assets/sprites/gameplay_atlas.svg`. Floors and walls use `game/house/graybox_tiles.svg`. The artwork was created for the project, uses no external assets, and requires no third-party attribution. The MIT license in `LICENSE` applies.
- M4-05 adds a startup Main Menu with original illustrated splash art, Play, How to Play, Credits, and Audio Settings. Close dialogs with their button or `Esc` without creating a round.
- M4-06 adds contextual first-round tips, six distinct outcome screens with statistics, and Restart/Main Menu transitions. The final objective remains visual and leaves the need to return to Sandbox implicit.
- M4-07 integrates `App/AudioController`, separate `Music`/`SFX` buses, original background music, and the eight mandatory sound effects. Audio Settings in Main Menu and Pause apply mute immediately and save independent `music_enabled`/`sfx_enabled` settings through `ConfigFile` to `user://settings.cfg`. If saving fails, the settings still work in memory. In Web, music starts after the first click or keypress and continues during pause, while gameplay SFX pause and Restart clears SFX from the previous round. NPC noise events and visual cues are independent of the audio mixer. [Audio sources, reproducible source files, and MIT license](assets/audio/LICENSES.md).

### Core M3 mechanics carried forward

- Controls, navigation, detection, Chase/Capture, round rules, results, and Restart carry over from M2. Temporary test actions remain isolated in `tests/fixtures/`.
- After the first escape, a temporary Sandbox visit lasts 30 s. The HUD shows the time remaining, and the cell pulses with an audio alert in the final 5 s. Leaving starts a 10-second cooldown. The initial escape and entry for a final result bypass it.
- When the Sandbox stay expires, the AI relocates to the nearest available Mimic device, using a stable map order. Devices under inspection or on cooldown are excluded. If there are no candidates, the AI uses validated Sandbox exit points. Relocation grants no anger and keeps the AI's position hidden from the NPC.
- `MimicSlot` holds suspicion and timers separately from shared Resources. Suspicion rises while occupied, warns at 50%, requests one inspection on crossing 100%, and falls by 10 percentage points per second while empty. Re-entry into the same device is blocked for 3 s. The normal stay limit is 15 s, with a warning 2 s before a safe forced exit.
- The Developer investigates audible noise, a suspicious device, or the AI's last seen location. The Developer cannot capture the AI through an occupied device while approaching it and checks occupancy when the inspection ends.
- Playtest follow-up (REVIEW) has noisy malfunctions repeat their gameplay signal every 4 active seconds until repaired, with the same hearing radius. Quiet actions and the Router secret remain quiet. Each patrol shuffles distinct hand-authored points and avoids an immediate repeat across two patrols. An interrupted patrol resumes. Targeted regression command: `godot --headless --path . --script res://tests/runner.gd -- 'adaptive NPC'` (not run in this iteration).
- Five difficulty profiles from Calm to Berserk change speed, vision, and patrol frequency. First reaching 100% triggers the 25-second Final Hunt once. Berserk immediately applies a 5-second limit to an occupied Mimic device, counting time already spent, and doubles suspicion gain. The hidden Session Timer lasts 360 s.
- `RoundRules` resolves six outcomes in the order defined in ARCHITECTURE §11.3. Timeouts return the AI to Sandbox. The outcome is set once. The HUD shows the Final Hunt countdown and keeps the Session Timer and explicit return instructions hidden.
- The HUD shows anger percentage and level, a bonus segment above 100%, sabotage progress, hiding-place state, and detection or inspection warnings. `Esc` pauses an active round. `Esc` or `Resume` resumes it without losing gameplay time.
- The runner checks timing boundaries without waiting 360 s, along with conflicting outcomes, pause, Restart, and M2–M4 regressions. Tests use their own definitions and leave gameplay Resources intact. Gate M3 and M4 await the project owner's acceptance.

## Web build and manual smoke test

Install export templates `4.7.2.stable` to match Godot. The `Web` preset uses the Compatibility renderer with threads disabled and excludes the runner, baker, geometry validator, fixture probe, and local `build/` artifacts from the PCK.

```bash
mkdir -p build/web
godot --headless --path . --export-release Web build/web/index.html
python3 -m http.server 8000 --bind 127.0.0.1 --directory build/web
```

Open `http://127.0.0.1:8000/` in a desktop browser to check the M4 gameplay slice:

1. Main Menu appears on launch. Open `?`, Credits, and Audio Settings, then close each via its button or `Esc`. Toggle Music independently of Sound Effects and press Play. The first round starts in Sandbox with a controls tip. Press E to leave.
2. Perform all eight standard actions, including `Disco Lights` in the bedroom in place of `Delete All Logs`. Check their distinct effects and cancel an action by releasing E. All standard actions together leave anger at 100%.
3. The Server offers only `Drop the Database`. The Router has no E prompt below 100%, but Space lets you hide inside it. Repeated and canceled actions award no anger.
4. Trigger `Brew Endless Coffee` within 96 px of the Developer while outside direct line of sight. The NPC must investigate the coffee machine coordinates. Verify that quiet actions generate no noise.
5. Press Space to enter each of the five hiding places. Check the distinct cues: a blinking LED for Router, a screen glitch for Work PC, a pulsing ring for Smart Speaker, static for Television, and changing digits for Alarm Clock. Suspicion reaches 100% in 12, 6, 8, 10, and 8 seconds, respectively.
6. Check voluntary exit and re-entry. The same device is blocked for 3 s, other hiding places remain available, and suspicion persists. While inside, check the warning 2 s before the 15 s limit and the forced exit at the limit. The tests also check safe fallback exits.
7. Wait for the Developer to inspect an occupied Mimic device. If the AI stays inside until the inspection ends, the Developer catches it. Leaving earlier prevents capture through the empty device. If the Developer sees the AI enter, the NPC should inspect that device.
8. Reaching 100% starts the one-time 25-second Final Hunt. Return to Sandbox for `AI WINS`, or complete `Dial Up` on Router and return voluntarily at 115%. With 7/8 standard sabotages the result is `SECRET WIN`; with 8/8 it is `PERFECT WIN`. The secret leaves the Hunt timer unchanged. Check the secret from inside Mimic, cancellation, pause, SFX mute, and reset on Restart.
9. On the result screen, verify the outcome reason, anger, sabotage count, time, Restart, and Main Menu. Try both transitions. Restart creates a clean round. Main Menu restores the startup scene with pause cleared.
10. Repeat the checks for Sandbox 30/10 s, occupied and empty inspections, pause, and a clean `Restart`. Timers and suspicion should freeze on `Esc` and continue from the same values after `Resume`.

### M4-07 audio check

1. Open a fresh Web build over HTTP. Music waits for user input. Click SOUND and turn off only Music. SFX should stay on. Reload the page and open SOUND again. The values should persist. Repeat with the opposite combination on the same origin and port with browser storage available.
2. Start a round and press Esc → Audio Settings. Change an audio setting, then close the dialog using its button or Esc. The game should still show PAUSED. Resume or Esc from the pause menu resumes the round. Music continues during pause, and gameplay one-shot SFX pause.
3. With SFX on, check the brief interaction confirmation, ascending sabotage success cue, detection alert, descending and ascending Mimic enter and exit cues, low Berserk cue, and distinct victory and defeat tunes. Check Sandbox and Mimic warnings separately. With both channels muted, visual progress, device effects, detection indicators, the HUD, and result screens should communicate the same events.
4. Turn off Sound Effects and trigger noisy sabotage near the Developer while outside its view. The NPC should investigate the source as usual. Check Restart and Main Menu after an outcome. Settings persist, music does not start a second layer, and SFX from the previous round do not carry over.

The project owner manually verifies controls, readability, NPC behavior, and audio in the browser in addition to automated checks and export. Only the project owner confirms Gate status and `DONE`.

Serve `index.html` over HTTP to avoid the browser’s `file://` restrictions. Stop the HTTP server with `Ctrl+C`. The exported files are in the Git-ignored `build/web/` directory. The automated `NavigationProbe` checks the physical route using a test fixture. A manual playthrough is still required.

To rebake the saved navigation after editing static geometry, import the project first and then run `godot --headless --path . --script res://tests/bake_navigation.gd`. Use the runner command above to check the baked resource and that the route is traversable.

## CI

The `.github/workflows/ci.yml` workflow pins Godot `4.7.2.stable.official.ed1daf0bf`, imports the project, and runs the headless runner. The local CI equivalent is:

```bash
godot --version
godot --headless --path . --editor --import
godot --headless --path . --script res://tests/runner.gd
```

Web exports also require the `4.7.2.stable` export templates. CI import and runner checks work without them.

## License

The project uses the MIT License. See [LICENSE](LICENSE) at the repository root for the full text and copyright notice.

## Gate M0 checks

- **Godot and Rider:** Open the project in Godot `4.7.2` and JetBrains Rider. Headless import and a scene launch provide technical checks. Open the project in the GUI of both applications as well.
- **Headless runner:** Run the import and test commands above. The runner must report `actual` / `expected` values and finish with `failures=0`. It must exit with a nonzero status on failure.
- **Web and controls:** Export the build, serve `build/web/` over local HTTP, and verify in a desktop browser that the startup scene loads and WASD or arrow keys move the character. Verify scene startup and input separately from the export files returning HTTP 200.
- **CI:** Check the GitHub Actions workflow result. Local import and runner commands match the local checks. The workflow run itself is confirmed on GitHub.

## Gate M1 checks

- **Map and player:** The runner checks CanvasItem bounds across the House with the canvas transform and actual viewport, as well as Sandbox points and `PatrolPoints`. Negative checks confirm that it detects camera zoom and off-screen visuals.
- **Navigation:** The runner waits for NavigationServer to synchronize, compares the saved polygon with an independent fresh bake of all House obstacles, and physically moves a test fixture through the rooms and the alternate entrance. It checks collisions, position jumps, and an unreachable target. This confirms geometry and the fixture route. A player playthrough is a separate check.
- **Web and owner acceptance:** Export and Chrome smoke confirm that the Web build starts and basic browser interactions work. Use the manual steps above in a desktop browser to evaluate the full route and map readability. The project owner determines whether Gate M1 is accepted.

## Gate M2 checks

- **Win and capture:** The runner checks a standard win at 100%, capture in the open, and capture while hidden. After capture, the result appears once the AI is back in Sandbox.
- **Sabotage and detection:** The runner checks one-time credit, cancellation, vision and obstacles, escaping pursuit, inspection of a witnessed Mimic entry, and protection of the hidden AI's location.
- **Result and Restart:** The runner checks the `AI WINS` and `AGENT CAPTURED` screens, statistics, and the button and `R` key, both of which create a clean `Round`.
- **Owner acceptance:** The browser scenario above covers M2 regressions. Run the manual playthrough in addition to technical checks and export.

## M3-05/06 slice checks

- The headless runner checks the Session Timer, a single Final Hunt, exact timer boundaries, priority for simultaneous deadlines/capture/win, automatic containment on timeout, freezing while paused, Berserk applied to an occupied Mimic device, all five outcomes, and one-time outcome resolution.
- Tests use controlled `delta` and a temporary copy of the eight-sabotage catalog. The test configuration stays outside the default balance and Web PCK.
- For Web smoke testing, serve `build/web/` at `http://127.0.0.1:8000/`. Headless Chrome `159.0.8154.33` loaded the scene (`canvas 756×413`). Pressing `D` moved the AI about 31 px right, and the `E` prompt was visible after release. The project owner still needs a normal desktop browser check and a manual playtest.

## Gate M3 / M3-09 handoff

- [Technical check matrix and Gate M3 manual playtest scenarios](docs/GATE_M3_PLAYTEST.md).
- The project owner determines Gate and `DONE` status after manual evaluation. The agent left `ROADMAP.md` checkboxes untouched.

## Gate M4 / M4-08 handoff

- The Web build is at `build/web/index.html`. Use the local HTTP server command above. The Gate remains in REVIEW pending the project owner's decision. [Technical report and manual acceptance checklist for Gate M4](docs/GATE_M4_PLAYTEST.md).

## M4-01 — Map layout (REVIEW)

The map retains the four zones in GDD §4.1 and the placement and geometry of the nine M4-01 markers. M4-02/M4-03 replaced interactive markers with gameplay sabotage Resources and five stationary Mimic devices. Smart Light now performs Disco Lights. Automated checks cover device reachability from the study, the full NPC route, and walls and furniture as physical and line-of-sight obstacles.

For manual verification, use the commands above to export the Web build and open it over HTTP:

1. Inspect the entire map: the study (`SERVER`, `WORK PC`, `ROUTER`), kitchen (`COFFEE MACHINE`, `SMART SPEAKER`), living room (`TELEVISION`, `ROBOT VACUUM`), and bedroom (`SMART LIGHT`, `ALARM CLOCK`). Verify that Sandbox and its exit points are visible in the study.
2. Walk the loop from study → kitchen → living room → bedroom → study. Then check the alternate route through the bedroom's southern passage and the study's western passage. Each room should have an exit.
3. Cross doorways in both directions. Check that the AI and Developer collide with walls and large furniture and move freely through doorways. The Developer should navigate obstacles at all patrol points and return to the Work PC.
4. Check line of sight through an open doorway and behind walls and large furniture. Obstacles should block direct sight. Verify that device markers leave passages clear and create no extra interaction prompts.
5. Check the existing Sandbox start, exit with `E`, and availability of the new M4-02/M4-03 devices. The layout itself should leave state, timers, anger, and round outcomes unchanged.

Manual play and map acceptance by the project owner follow the Web build and automated checks. Gate M3 and M4-01 remain in `REVIEW`. This entry records no Gate or AC acceptance. M4-02 and M4-03 were also handed over in `REVIEW`.

## M4-04 — Gameplay art (REVIEW)

For visual acceptance, use the commands above to export the Web build and open it over HTTP in a desktop browser:

1. Inspect all four rooms. Tiles and furniture should be distinguishable by function, and Sandbox should stand out with its digital glow. Check that the map and its markers stay in frame when resizing the window.
2. Watch the AI during play. Its periodic glitch should be distinct from the stable Developer sprite. The Developer changes stride during patrol and shows an alert expression while investigating or chasing. View direction has a separate indicator.
3. Inspect the nine interactive devices, including Smart Light and the Router secret. Each object should be recognizable by silhouette, with readable name and state near the sprite. Complete the actions and verify that each has a distinct effect icon.
4. Enter the five Mimic devices and observe their anomalies and text indicators for state and suspicion. Safety, suspicion, detection, and inspection should each have cues beyond color.

The original raster-style shapes use pixel-based vector primitives in SVG and no third-party imagery. Chrome smoke and export confirm that the Web scene loads. The project owner still needs to assess readability, scaling, and game states manually. M4-04 was handed over in `REVIEW`; Gate and `DONE` remain unmarked.

## Experimental camera — REVIEW

At the project owner's request, the camera follows the AI and shows about one room and part of the next. The world occupies the frame between fixed HUD panels. The `DEV` marker points toward the off-screen Developer at all times, even before the AI is detected. NPC rules, navigation, collisions, and interactions were unchanged.

Settings in `game/config/experimental_camera.tres`:

- `magnification = 1.35` sets the world zoom (a usable view of about 510×252 world px).
- `smoothing_speed = 7.0` sets follow smoothing speed.
- `house_bounds` defines the outer house bounds, and `world_frame` defines the gameplay frame in logical 960×540 coordinates.
- `relocation_snap_distance = 180` snaps the camera when the AI makes a large jump in position.
- `follow_enabled = false` restores the original fixed full view and hides the frame and marker. Restart the round after editing the Resource.

The baseline full view is in Git. HEAD before the experiment was `e0b1310`, and the last camera scene commit was `4bad355`. The project owner's uncommitted changes were preserved. The camera can be switched through the setting without reverting the working tree.

```bash
# Camera checks at all three resolutions
godot --headless --path . --script res://tests/camera_preview.gd
# Also capture PNGs if a graphical environment is available
godot --path . --script res://tests/camera_preview.gd -- --capture
# Serve the prepared experimental Web build
python3 -m http.server 8016 --bind 127.0.0.1 --directory build/camera-web
```

Open http://127.0.0.1:8016/. Walk through the four rooms and along outer walls. The AI and devices should remain visible within the gameplay frame, the camera should follow smoothly, and HUD size should stay fixed. With SFX off, check the DEV marker before detection, the chase, and a Mimic inspection. If the marker disappears, the NPC should already be in frame. Check forced Sandbox relocation, pause, Restart, and return to Main Menu. Repeat at 960×540, 1280×720, and 1920×1080. The project owner assesses readability and usability manually. The experiment leaves Gate status unchanged.

### POL-B — Environment (REVIEW)

Decor in all four rooms sits on existing furniture. Router and Server display idle indicators. The TV changes images and shows static when broken. Mimic and the Router secret keep distinct cues. Short angular flashes mark completed sabotage. The malfunction icon moves slightly until repair. Pause freezes the effects.

```bash
godot --headless --path . --script res://tests/runner.gd -- POL-B
mkdir -p build/pol-b
godot --headless --path . --export-release Web build/pol-b/index.html
python3 -m http.server 8020 --bind 127.0.0.1 --directory build/pol-b
```

The build is at http://127.0.0.1:8020/. Screenshots are in `build/pol-b-story-review/{study,kitchen,living_room,bedroom,sabotage}.png`. See the POL-B entry in `docs/DEVLOG.md` for actual checks and limitations. For acceptance, inspect all four rooms, perform a sabotage, compare idle indicators with Mimic, wait for repairs, and verify that animations stop on pause.

### SECRET WIN / PERFECT WIN — REVIEW

At 115% with the secret complete, 7/8 standard sabotages yield SECRET WIN!, and 8/8 yield PERFECT WIN!. Both require a voluntary return before the deadlines. New artwork carries forward the characters' main menu designs.

The build is at `build/secret-perfect-web/index.html`. Run `python3 -m http.server 8034 --bind 127.0.0.1 --directory build/secret-perfect-web`, then open `http://127.0.0.1:8034/`. The comparison is at `build/secret-perfect-review/comparison.png`. Screenshots show staged preview data. In normal play, the statistics come from RoundResult. [Report with details and limitations](docs/qa/SECRET_PERFECT_WIN_REVIEW.md).
