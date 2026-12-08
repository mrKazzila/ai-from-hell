# SECRET WIN / PERFECT WIN

[Original in Russian](SECRET_PERFECT_WIN_REVIEW.ru.md)

Status: **REVIEW**, 2026-12-08. Branch main, base `16f36d2`, uncommitted changes. Related tasks M3-06 / M4-06 / M5-02, AC-04.9, AC-08.2/5/7/8, and E2E-02/11. Gate acceptance is pending.

## Logic

- AI WINS: reach 100%, skip the secret, and enter voluntarily before the deadlines.
- SECRET WIN: 115%, secret, 7/8 regular sabotages, and voluntary entry before the deadlines.
- PERFECT WIN: 115%, secret, 8/8 regular sabotages, and voluntary entry before the deadlines.
- Priority: Session Expired → Emergency Containment → Agent Captured → Perfect → Secret → AI Wins.
- RoundController passes the actual regular sabotage count to RoundRules. The UI receives the final RoundResult. The secret is excluded from the regular action count. The SECRET_WIN enum value was appended, keeping earlier enum values intact. The new result uses WIN audio.
- Rewards, repeated scoring behavior, the 25-second hunt, global deadline, and NPC are unchanged.

## Design and artifacts

New original imagegen illustrations reference the project's Main Menu and existing results. The Developer retains his orange hoodie, hair, and round glasses. AI stays inside the Sandbox. SECRET uses a sly gesture, a wink, and a router. PERFECT shows exuberance and comic defeat amid the effects of several sabotages.

Titles: SECRET WIN! / PERFECT WIN!. Subtitles: “A little secret. A big headache.” / “Every system. Maximum chaos.” The shared card, theme, Play Again focus, mouse/keyboard support, and actual statistics are preserved.

- Build: `build/secret-perfect-web/index.html`.
- Side-by-side comparison: `build/secret-perfect-review/comparison.png`.
- Individual captures of all six outcomes at 960×540, 1280×720, and 1920×1080: `build/secret-perfect-review/screenshots/`.
- Captures are previews with explicitly prepared data. During play, the values come only from RoundResult. Manual completion remains separately verifiable.
- Provenance, license, and exact prompts: `assets/ui/result_art.md`, `assets/ui/LICENSES.md`.

## Project owner verification

Run `python3 -m http.server 8034 --bind 127.0.0.1 --directory build/secret-perfect-web` and open `http://127.0.0.1:8034/`.

1. Reach 100% and return without the secret for AI WINS.
2. Leave Television uncompleted, finish the other seven, trigger Dial Up, and return before the deadlines. Expect SECRET WIN!, 115%, 7, and the secret badge.
3. Complete all eight plus Dial Up and return. Expect PERFECT WIN!, 115%, 8, and the secret badge.
4. Check Play Again with keyboard/R, Main Menu with the mouse, and a clean start for the next round.
5. Compare artwork and text readability in the browser. The full manual playtest with the NPC remains for the project owner.

## Changed files in this iteration

- `game/round/round_result.gd`, `round_rules.gd`, `round.gd`, `result_screen.gd`.
- `assets/ui/result_secret.webp`, its `.import`, `result_perfect.webp`, `result_art.md`, `LICENSES.md`.
- `tests/runner.gd`, `tests/ui_preview.gd`.
- `README.md`, `docs/GDD.md`, `MVP.md`, `ARCHITECTURE.md`, `ROADMAP.md`, `DEVLOG.md`.
- `docs/qa/PERFECT_WIN_BALANCE_REVIEW.md` and this report.

Incoming runner and DEVLOG changes were preserved. The existing order matrix test was adapted for SECRET WIN. The incoming `docs/qa/PLAYTEST.md` is unchanged. No commits.

## Checks

- Godot import — PASS, exit 0.
- Web export — PASS, exit 0, `build/secret-perfect-web/`.
- Graphical `tests/ui_preview.gd -- --results --capture` — PASS: all 6 outcomes × 3 resolutions, `UI layouts: failures=0`. Godot reports 4 ObjectDB instances / 1 resource on preview exit, which is separate from layout bounds.
- `tests/runner.gd -- 'perfect win'` — PASS, 2 groups, 105 checks. Covers the order matrix, real catalog at 7/8 and 8/8, secret, and voluntary return.
- Browser smoke — NOT RUN: CUA returned `Browser is not available: chrome` and the available browser list was empty. No full manual playtest.
- Local Godot case warnings for `Library/Application Support/Godot` relate to the installed environment.
- `git diff --check` — PASS.

Full runner on baseline HEAD `16f36d2` in a separate copy: 111 groups, 2323 checks, 13 failures. Failures: two NPC stalls at patrol waypoints, two Work PC coordinate mismatches, two relocation/HUD failures after Sandbox expiration, five detection/investigation checks, and two NPC return-to-Work checks. Log: `build/secret-perfect-review/baseline-tests.log`. Unrelated mechanics were outside this iteration's changes.

Final full runner — **FAIL**, exit 1: 112 groups, 2637 checks, 13 failures. The list and actual/expected values of all 13 failures exactly match baseline HEAD, including duplicates. New win scenarios, presentation, WIN audio, and Restart/Main Menu across six outcomes passed. Log: `build/secret-perfect-review/tests.log`. The existing failures remain an acceptance limitation.

The local HTTP server stays on port 8034 for REVIEW. No commit was made.
