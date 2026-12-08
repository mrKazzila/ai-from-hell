# M5-04 — Bugfix & Stabilization

[Original in Russian](STABILIZATION_REPORT.ru.md)

Status: REVIEW. Base: `52b680e` with uncommitted changes. M5-05 is separate.

## Sources and limits

The project owner reported M5-03 complete. The available `PLAYTEST.md` retains the protocol, empty cards, and the earlier statement that external playthroughs had yet to take place. The repository has no actual participant records, frequencies, or results. The findings below report reproduced technical regressions from the runner. Session notes are needed to verify that all M5-03 observations are accounted for.

Reviewed ROADMAP, GDD, MVP, Architecture, BALANCE_REPORT, AC_MATRIX, MANUAL_CHECKLIST, DEVLOG, and current scenes and tests. Earlier QA reports cover previous revisions. Their PASS results do not carry over automatically to this build.

## Issues

| ID | Priority | Reproduction and cause | Fix / status |
| --- | --- | --- | --- |
| ST-01 | P1 | The patrol skips reachable waypoints. The runner records a target change 78–378 px away from it. Diagnosis: an empty path and final position `(0,0)` at the start of a new route. | Retry a limited number of empty responses on subsequent physics frames, keeping movement speed and requiring actual travel. The check still requires reaching every waypoint. |
| ST-02 | P2 | Hidden DeviceLocations/WorkPC remained at `(320,160)` when the real device moved to `(400,160)` in commit `3ccc125`. | Synchronized the marker and kept the location check. |
| ST-03 | P2, QA | The catalog test expects the old Work PC coordinate. | Updated the expected coordinate to match the approved move. |
| ST-04 | P2, QA | The Sandbox test requires Work PC as the closest Mimic even though the Router is now closer. Two failures came from that stale expectation. | Check the selection of the closest available candidate before the deadline and the actual destination in the HUD. Separate existing checks for selection and exceptions remain. |
| ST-05 | P2, QA | The NPC return test places AI at `(224,112)`, outside the 160 px vision range of the new starting point `(400,160)`. The unsatisfied detection precondition causes seven subsequent failures. | Place AI 80 px from the current starting point, set the facing direction explicitly, and check detection, last known position, and physical return. |
| ST-06 | P2, QA | The manual checklist describes Delete All Logs, five results, and old PERFECT conditions. | Align scenarios with eight regular actions, Router, and six outcomes. |

The available results contain no confirmed P0 issues. P3 proposals and design changes were deferred pending participant records. Balance, GDD, MVP, and win conditions are unchanged. SECRET WIN requires 7/8 + Router, and PERFECT WIN requires 8/8 + Router. Both require 115% and voluntary return before the deadlines.

## Checks

Baseline full runner: **FAIL**, 112 groups, 2637 checks, 13 failures. Log: `build/m5-04-review/baseline.log`. After correcting the QA preconditions and marker: 112 groups, 2637 checks, 2 patrol failures (`tests.log`). Focused Sandbox and return-to-work checks passed. An experimental delay for all navigation requests caused captured-AI return regressions and was removed entirely from the final build.

Final full runner — **PASS**, exit 0: 112 groups, 2637 checks, 0 failures (`build/m5-04-review/verified.log`). The full runner covers Camera2D, room transitions, collision, perception/chase/capture, Mimic/Sandbox, eight sabotages, Router, timers, six outcomes, HUD, Pause, Restart, and Main Menu. Browser and manual acceptance remain separate.

- Godot import — PASS, exit 0 (`import.log`).
- Web export to `build/m5-04-web/index.html` — PASS, exit 0 (`export.log`).
- `git diff --check` — PASS. Temporary `[M5-NAV]` diagnostics were removed.
- Local Godot/godot installation case warnings and the expected read error from a deliberately corrupted ConfigFile in the negative test remain. No new script/resource errors or gameplay-impacting warnings were found.
- Browser smoke and manual playthrough — NOT RUN in M5-04. M5-05 has yet to start.

## Remaining limitations

No confirmed defects remain open among those reproduced by the runner. The existing integration test verifying physical arrival at every patrol waypoint exercised ST-01. It cannot rule out every rare navigation issue. Without actual M5-03 session cards, the completeness of external playtest feedback is unverified. Assessment of camera, UI, audio, and browser behavior remains for the project owner's acceptance.

## Build and manual acceptance

Build: `build/m5-04-web/index.html`. Run `python3 -m http.server 8035 --bind 127.0.0.1 --directory build/m5-04-web` locally and open `http://127.0.0.1:8035/`.

1. Start a round, leave the Sandbox, and walk through all four rooms. The camera follows AI, leaves no empty areas, and keeps HUD/DEV readable.
2. Wait for the Developer to patrol. Check movement between rooms without skipped waypoints or stalls. Enter his line of sight, hide behind a wall, and check last-known-position search and contact capture.
3. Before the threshold, return to the Sandbox and wait for relocation. The HUD must show the actual device. Check Mimic exit/re-entry and NPC inspection.
4. Reach AI WINS without the secret, SECRET WIN with 7/8 + Router, and PERFECT WIN with 8/8 + Router. After the secret, anger stays at 115% and Hunt does not extend.
5. Check capture, Emergency Containment, and Session Expired. After each result, check Play Again/R and Main Menu.
6. Check Pause/Resume during an action and Hunt, audio, and button focus. The M5-05 browser matrix requires separate verification.

## Changed files

`game/developer/developer.gd`, `game/house/house.tscn`, `tests/runner.gd`, `docs/qa/MANUAL_CHECKLIST.md`, this report, and `docs/DEVLOG.md`. The incoming `docs/qa/PLAYTEST.md` was preserved. No commits.
