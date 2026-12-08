# POL-C — Character & HUD

[Original in Russian](POL_C_CHARACTER_HUD_REVIEW.ru.md)

Status: **REVIEW**. POL-07, POL-08. Base `7252ddc`, branch `main`, with uncommitted changes. The project owner accepted POL-A, with explicit confirmation in the POL-B section of DEVLOG. POL-01–POL-04 are DONE. POL-09–POL-12 were not started.

## Implementation

- Five persistent expressions follow Calm → Annoyed → Suspicious → Furious → Berserk. The world emotion badge and portrait share Godot-native drawing for eyes, eyebrows, and mouth, and use one palette.
- Brief reactions: confirmed detection `FOUND YOU!`, lost trail `WHERE?!`, noticed sabotage `WHAT?!` / `BROKEN!`, level increase `ENOUGH!`, and transition to Berserk `BERSERK!`. The last has visual priority for its duration. Sabotage awareness still comes only from existing NPC observations and audible events.
- A reaction lasts 0.9 s with a small badge displacement and redraws limited to about 12 updates/s. No idle redraw. The portrait updates only when the level or reaction changes. Collision, root transform, movement, perception, and FSM are unaffected by animation and timing.
- The vertical meter keeps its position: colored fill to 100%, gold bonus segment for 100–115%, readable actual percentage, and threshold labels at 25/50/75 with a contrasting backing. Thresholds come from the active DifficultyProfile without copying gameplay rules into the HUD.
- Increases trigger a fading highlight of the fill, frame, and percentage for 0.65 s. The first 100% threshold highlights for 1.1 s alongside the existing BERSERK MODE / Final Hunt. No new continuous meter animation. Pause freezes the presentation and a new Round resets it.
- AngerMeter, balance, timers, outcomes, navigation, and FSM are unchanged. Existing Repair behavior remains as it was. Session Timer and explicit final objective hints remain absent. No new dependencies or external assets.

## Verification results

| Check | Result |
| --- | --- |
| Godot 4.7.2 headless import | PASS, exit 0 |
| `godot --headless --path . --script res://tests/runner.gd -- POL-C` | PASS, 71 checks. Boundaries 0/24/25/49/50/74/75/99/100/115, both fills, reactions, portrait matching, no FSM writes, pause, and new round |
| Full `tests/runner.gd` after fixes | PASS, 105 groups, 2229 checks, 0 failures, including detection, Chase/Capture, navigation, pause, and Restart |
| `godot --headless --path . --script res://tests/ui_preview.gd` | PASS, failures=0, shared screens and HUD at 960×540 / 1280×720 / 1920×1080 |
| `godot --path . --script res://tests/ui_preview.gd -- --character --capture` | PASS, failures=0, 36 snapshots: 6 anger values and 6 reactions × 3 resolutions |
| `godot --headless --path . --export-release Web build/pol-c-character-web/index.html` | PASS, exit 0 |
| Chrome, real Web export over HTTP | Partial PASS: Main Menu → Play, HUD 0%, Calm in the world and portrait, Pause/Resume. Build left paused |
| Full browser playthrough, all emotions in live Web, 100/115%, console, FPS measurement, Firefox/Safari | NOT TESTED |

The first POL-C pause test paused before NavigationServer was ready. Two FAIL results came from test setup and were resolved by waiting for an active round through the existing helper. The final full run passed. The sandbox initially restricted writing editor_settings during import. The rerun outside the sandbox succeeded. The local Godot/godot directory case warning remains in the logs. The full runner's ConfigFile error is expected because the test deliberately reads a corrupted file. Its checks pass.

## Build and manual checklist

Build: `build/pol-c-character-web/index.html`. The REVIEW build is served at `http://127.0.0.1:8027/`.

To restart the server, run `python3 -m http.server 8027 --bind 127.0.0.1 --directory build/pol-c-character-web`.
Captures and logs are in `build/pol-c-character-review/`. The preview uses prepared state and does not replace release gameplay. Test previews are excluded from the Web preset.

1. Start a new round. Check 0%, Calm, and empty main and bonus segments. Sabotage up to 25/50/75/100%. Expression, level label, and color should change with brief reactions on increases. Threshold numbers should stay readable even during bright flashes.
2. Enter direct line of sight, then move behind a wall. Check that `FOUND YOU!` / `WHERE?!` agree in the world and HUD. NPC movement and investigation continue normally, and capture does not wait for a reaction to end. Sabotage a device the NPC can see or hear to check `WHAT?!` / `BROKEN!`.
3. At 100%, check `BERSERK!`, the bared-teeth expression, full red main bar, empty bonus segment, and existing Final Hunt. After the Router secret, verify 115%, full gold bonus, the same Berserk state, and no timer restart.
4. Press Esc during a reaction. The expression and highlight freeze, then continue on Resume. After an outcome, press Play Again and check 0%, Calm, and no stale reaction.
5. Check HUD and world badge readability at 960×540 and scaled to 1280×720 / 1920×1080. Check that they do not newly obscure a device or warning.

Automated checks and the partial smoke test leave owner assessment of readability, Web smoothness, and a full playthrough pending. DONE was not set. No commit or push. Proposed commit: `feat(presentation): polish developer emotions and anger HUD`.


## Developer consistency fix (2026-12-04)

Status: **REVIEW**. The project owner noticed different clothes: HUD `#607d98`, gameplay `#bb545c` / `#d47c68`, and an orange hoodie in Main Menu and the five current result WebPs. The HUD geometry and atlas used independent palettes.

The selected canonical design is the warm look from Main Menu: an orange hoodie, dark undershirt, tousled dark-brown hair, and glasses. The [palette and character reference](../../assets/sprites/developer_reference.md) records colors and asset matching. The HUD and all four atlas frames now agree: base `#cf7138`, highlight `#f29a50`, shadow `#8d452b`, drawstrings `#f2c076`. The hood, glasses, and hair preserve identity across emotions. Anger color only appears in a separate indicator. The retained `main_menu_splash.svg` was also fixed. All five active result WebPs were inspected. Their outfit already matched, so regenerating them was unnecessary. Older result SVGs contain no Developer.

Checks repeated for this fix:

- Import — PASS, exit 0. An intermediate import found an invalid `draw_polygon` call with Color. Switched to `draw_colored_polygon` and repeated import without SCRIPT ERROR.
- `tests/runner.gd -- POL-C` — PASS, 71 checks, 0 failures for portrait state, matching world reactions, pause, and reset.
- `tests/ui_preview.gd -- --character --capture` — PASS, failures=0. 36 frames at three resolutions and a new 35-combination sheet (5 levels × 7 expressions). Visual inspection of `build/pol-c-character-review/screenshots/developer_reference_960x540.png` and the 75% gameplay screenshot confirmed orange clothes throughout and consistent HUD/world appearance.
- Web export — PASS, exit 0. Updated `build/pol-c-character-web/index.html`. REVIEW server remains at `http://127.0.0.1:8027/`. Reload any previously opened tab.
- Full runner and another browser smoke test after this visual fix — NOT RUN. The results above cover the previous slice.

Logs: `build/pol-c-character-review/consistency-{import,capture,focused,export}.log`. Gameplay rules and FSM stayed the same. Changes remain uncommitted on top of the previous POL-C work. Proposed commit for the fix: `fix(presentation): unify developer character palette`.
