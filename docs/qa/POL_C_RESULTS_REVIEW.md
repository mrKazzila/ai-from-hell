# POL-C — Result Screens Polish

[Original in Russian](POL_C_RESULTS_REVIEW.ru.md)

Status: **REVIEW**. Codex, 2026-12-04. Base `dae75c4`, branch `main`, uncommitted changes. No commit or push. The project owner approved extending POL-C to results within the same task ID and Gate statuses.

## Changes by outcome

Shared 744×508 card in a 960×540 viewport: title, central two-character illustration, emotional subtitle, approved GDD message, three statistics, Play Again, and Main Menu. AI is in the Sandbox in all variants. The illustrations were created with built-in `imagegen` using the project's own Main Menu key art. Prompts and MIT attribution remain in `assets/ui/result_art.md` and `LICENSES.md`.

| Outcome | Expressions and visual accents | 960×540 capture |
| --- | --- | --- |
| AI_WINS | Pleased AI with a grin and thumbs-up, annoyed Developer, teal-green frame | [AI WINS](../../build/pol-c-review/screenshots/result_ai_wins_960x540.png) |
| PERFECT_WIN | AI with a crown and raised hands, furious and shocked Developer, gold, illustrated confetti, secret badge | [PERFECT WIN](../../build/pol-c-review/screenshots/result_perfect_win_960x540.png) |
| AGENT_CAPTURED | Developer's victory gesture, sad AI behind bars, coral frame | [AGENT CAPTURED](../../build/pol-c-review/screenshots/result_agent_captured_960x540.png) |
| EMERGENCY_CONTAINMENT | Alarmed AI in a sealed cage, wary Developer, amber lighting, beacon, and warning stripes | [EMERGENCY CONTAINMENT](../../build/pol-c-review/screenshots/result_emergency_containment_960x540.png) |
| SESSION_EXPIRED | Dejected AI, tired and calm Developer with closed laptop, cool blue palette and hourglass | [SESSION EXPIRED](../../build/pol-c-review/screenshots/result_session_expired_960x540.png) |

Statistics come from `RoundResult`: actual Anger, count of completed regular sabotages, and active elapsed time `m:ss.t`. The secret is marked separately and does not increase the regular action count. Preview values are prepared for snapshots and excluded from release gameplay.

Play Again gets focus immediately. Buttons support mouse and keyboard, and R still works. No extra animations or delays. The existing sequence returning captured AI before displaying the result is preserved. `RoundController`, `RoundResult`, `RoundRules`, timers, FSM, balance, InputMap, and App were not changed. The work affects AC-09.4 presentation and AC-08.6–08.8 transition regression checks.

## Checks

Godot `4.7.2.stable.official.ed1daf0bf`. Logs are in `build/pol-c-review/`.

| Command / check | Observed result |
| --- | --- |
| `godot --headless --path . --editor --import` | PASS, exit 0. `import.log` |
| `godot --headless --path . --script res://tests/runner.gd -- result` | PASS, 2 groups, 100 checks, 0 failures. Five illustrations and subtitles, GDD messages, data, secret, immediate focus, R, and transitions. `results-tests.log` |
| `godot --headless --path . --script res://tests/runner.gd -- 'M5 restart'` | Assertions PASS: 1 group, 235 checks, 0 failures. Both transitions via actual buttons for each outcome, clean Round, audio settings, pause before result, pause blocked after result, and frozen elapsed result time. `transitions-tests.log` |
| `godot --headless --path . --script res://tests/runner.gd -- 'M5 Final Hunt pause'` | PASS, 1 group, 7 checks, 0 failures. Both deadlines freeze. `pause-tests.log` |
| `godot --headless --path . --script res://tests/runner.gd -- 'Escape and Resume'` | Assertions PASS: 1 group, 22 checks, 0 failures. Esc and Resume, local timers, and action. `input-tests.log` |
| `godot --path . --script res://tests/ui_preview.gd -- --results --capture` | PASS, exit 0, 15 layouts, 0 failures, at 960×540, 1280×720, and 1920×1080. Reviewed all five base captures. `capture.log` |
| `godot --headless --path . --export-release Web build/pol-c-web/index.html` | PASS, exit 0. `export.log` |
| Chrome/macOS, normal exported game | PASS: load, Play, WASD, E, Esc/Resume, live capture and the new AGENT_CAPTURED with actual 0% / 0 and round time. Play Again with the mouse, a second capture and R, Tab → Enter in Main Menu, new Play, and Main Menu from Pause. Left the tab in Main Menu |
| `git diff --check` | PASS |

364 assertions across five targeted groups. The first run exposed an incorrect argument count in two added test checks. It was fixed and the final run was repeated. The first sandboxed import could not save user editor settings and was repeated with permission.

Godot environment diagnostics include a `Godot`/`godot` case warning in the macOS user directory. Some transition/input test processes also print `ObjectDB instances were leaked` and `resources still in use` on exit. For transitions, `--verbose` points to `quiet_intrusion.wav`/`AudioStreamPlaybackWAV`. The original M5 test from HEAD reproduced the same resource and warning (`baseline-transitions.log`). POL-C assertions still passed, and the audio subsystem was outside the change. Diagnostics were left visible.

The five new WebP sources total 667100 bytes, each 1400×500. Import settings are Lossy, quality 0.9, with no mipmaps. The screen uses one static TextureRect, without particles, shaders, or an added `_process`. No quantitative Web FPS profile was run.

## How to verify

Build: [http://127.0.0.1:8026/](http://127.0.0.1:8026/), files in `build/pol-c-web/`. The server remains up for REVIEW. Reproduction commands are in README.

1. Compare the five captures from the table. The 1280×720 and 1920×1080 variants are in the same folder. Assess expressions, title, statistics, and the differences between wins and losses.
2. Finish a round in the game and check the final values and message. Press Play Again or R. A new Round starts in the Sandbox with Anger and sabotages reset.
3. On a different result, go to Main Menu with the mouse or Tab/Enter, then Play. Check Esc/Resume in the new round. Esc on a result screen keeps Pause closed.
4. To recreate every capture, use `tests/ui_preview.gd -- --results --capture`. It runs an isolated preview excluded from Web export.

Limitations: neither the full live browser routes to both wins nor the two timeout paths were played. All five presentations and transitions had automated or native preview checks. The full suite, repository-wide lint, Firefox/Safari, and quantitative Web performance profiling were not run. Project owner visual acceptance is pending.

## Changed files

- `game/round/result_screen.gd`, `game/round/result_screen.tscn` — presentation, common layout, and button focus.
- `assets/ui/result_win.webp`, `result_perfect.webp`, `result_captured.webp`, `result_containment.webp`, `result_expired.webp`, and the five corresponding `.import` files — artwork and import settings.
- `assets/ui/result_art.md`, `assets/ui/LICENSES.md` — prompts, provenance, and license.
- `tests/runner.gd` — statistics/presentation regressions, updated button paths, and UI transition checks.
- `tests/ui_preview.gd` — `--results` mode, realistic prepared values, and 15 captures.
- `README.md`, `docs/DEVLOG.md`, `docs/qa/POL_C_RESULTS_REVIEW.md` — reproduction steps and report.

Captures, logs, and the Web build are in ignored `build/`. Proposed commit: `feat(ui): polish all five round result screens`.
