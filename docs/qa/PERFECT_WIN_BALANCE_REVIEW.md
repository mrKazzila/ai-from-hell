# PERFECT WIN — sabotage order review

[Original in Russian](PERFECT_WIN_BALANCE_REVIEW.ru.md)

> Project owner update, 2026-12-08: the earlier PERFECT WIN at 7/8 is now SECRET WIN, and PERFECT WIN requires 8/8. Rewards and the 25 s remain unchanged. The historical analysis from 2026-12-05 is preserved below. The new decision supersedes its conclusion that 8/8 was optional. Current verification: [SECRET_PERFECT_WIN_REVIEW](SECRET_PERFECT_WIN_REVIEW.md).

**Status:** REVIEW, 2026-12-05. Checked working branch `main` with an uncommitted test. GDD, rules, and settings stayed the same.

## Cause and reproduction

Eight rewards: Server 20%; Work PC, Smart Light, Smart Speaker, Robot Vacuum, and Alarm Clock 15% each; Coffee Machine and Television 10% each. They add up to 115%, with regular anger capped at 100%. Omitting Server leaves 95% across the remaining seven. Omitting any other action leaves 100% or 105%. Exactly **7 out of 8** sets of seven sabotages therefore start Final Hunt. The set without `Drop the Database` does not. Six actions cannot reach 100% because the best six add up to 95%.

| Order | Anger before threshold | Final Hunt starts | Then |
| --- | ---: | --- | --- |
| `Drop the Database` first, then five 15% actions and one 10% action | 20 + 75 = 95% | The seventh action for 10%, at 7/8 | Router `Dial Up` for 1.5 s, then Sandbox, `PERFECT_WIN` at 115% |
| Seven actions without `Drop the Database` | 95% | Eighth action `Drop the Database`, at 8/8 | Router `Dial Up` for 1.5 s, then Sandbox, `PERFECT_WIN` at 115% |

The first scenario can start the hunt far from the study. The second starts it at the Server, close to the Router and Sandbox. That gives the late Server a positional advantage. The existing BALANCE_REPORT describes winning routes with Server last and also explicitly lists PERFECT WIN after 7/8. The implementation and specifications contain no requirement to finish 8/8.

`AngerMeter.add_anger` caps regular anger at 100% and signals the threshold once. Only then does `RoundController` call `RoundClock.start_final_hunt` and unlock the secret. `Device.complete_sabotage` prevents repeating an action. `AngerMeter.add_secret_bonus` allows one bonus at 100% and caps the result at 115%. Subsequent regular actions leave anger at 115%. `RoundRules` checks 115%, `secret_completed`, and confirmed voluntary entry. The regular action count is outside its checks. The verified routes show no double scoring or way around the 115% cap.

## 25-second limit

A deterministic test on the release scene confirmed navigation paths from each device to the Router and onward to the Sandbox. For any last device, ideal movement time on those paths at AI speed, plus 1.5 s for `Dial Up`, is less than 25 s. This confirms both routes are geometrically possible without the NPC. Completing them with a chase, stops, collisions, and player error still requires manual attempts on a release build, recording the time left in the hunt.

## Manual checklist: early and late Server with the Developer NPC

Use the same release build for both attempts. Restart between them, with the same starting conditions and route for the other actions. Record the time from the start of Final Hunt to return to the Sandbox.

| Attempt | Sequence | Record |
| --- | --- | --- |
| A — early Server | Complete `Drop the Database` first and reach 100% at 7/8 | Room/NPC position at the threshold, chase/capture, time to Router, hunt time left after `Dial Up`, outcome and cause of failure |
| B — late Server | Complete the same other seven actions and finish `Drop the Database` last to reach 100% at 8/8 | Same measurements, including return time from the study |

In both attempts, perform `Dial Up` once after 100% and return to the Sandbox before 25 s. Do not use the Sandbox as temporary cover after Final Hunt starts. Repeat A and B at least three times each, varying the NPC's starting position or patrol phase across attempts. Compare the number of `PERFECT_WIN`, captures, and `EMERGENCY_CONTAINMENT` outcomes, and the time remaining on return. Record any NPC stall, blocked passage, or unclear cue. Keep the route the same throughout each comparison pair.

## Specification conformance and recommendation

The current logic conforms to GDD §7.1–7.2, MVP AC-04.3/04.7/04.9, and Architecture §11.2–11.3. Reaching 100% at **7/8 is valid**, and **PERFECT WIN does not require 8/8**. The first 100% unlocks the secret. Final Hunt lasts 25 s without extension. The rules are consistent. The difference is where the player and Developer NPC are when the threshold is reached.

**Project owner decision:** Keep the current rewards, win conditions, and 25-second Final Hunt. Keep game balance as it is until manual playtest results are available. Compare early and late Server using the checklist above, then submit the results for review.

## Checks

- `godot --headless --path . --script res://tests/runner.gd -- 'perfect win sabotage order matrix'` — PASS, 1 test, 57 checks covering all 8 sets of seven, two explicit orders, one-time threshold, secret, 115% cap, and direct device routes via the Router to the Sandbox.
- `godot --headless --path . --script res://tests/runner.gd -- secret` — PASS, 2 tests, 43 checks covering the real Router, cancellation, pause, deadlines, and `PERFECT_WIN` in a controlled scenario.
- The full runner, Web export, and manual playtest were not run in this iteration. Godot warned about the case of the local path to `godot.log`. Both commands exited with code 0.
