# AI from Hell — Developer Ambient Activities

[Original in Russian](DEVELOPER_AMBIENT_ACTIVITIES.ru.md)

**ID:** `M5-03-FB-01`
**Source:** Feedback from External Playtesting (`M5-03`)
**Type:** Approved UX and game-feel improvement. Technical bug fixes are out of scope.
**Status:** `DONE`
**Implementation:** A small separate iteration before `M5-04` final stabilization. Keep `POL-D` closed.

## 1. Problem

The Developer mostly sits at the computer or follows a patrol route. This works mechanically, but he comes across as a guard instead of a developer who lives in the house. That makes his character, the humor, and his reactions to AI's antics less apparent.

## 2. Goal and success criteria

Add 2–3 short, observable everyday activities and brief contextual thoughts or grumbles. Make the NPC feel more alive while **preserving the core gameplay loop**.

Players should sometimes see the Developer going about his own business and understand his intent from movement and a short animation. The NPC remains dangerous and can spot AI and react immediately.

### Out of scope

- New sabotages, device repairs, or changes to anger and rewards.
- Changes to detection ranges, speed, balance, timers, or pursuit routes.
- A full needs simulation for sleep, hunger, or time-of-day schedules.
- New outcomes or changes to `SECRET WIN` / `PERFECT WIN`.
- Redesigns of Main Menu or the result screens.

## 3. Three activities

| ID | Activity | Where | Base duration **on site** | Animation / cue | Condition |
|---|---|---|---|---|---|
| `COFFEE_BREAK` | Make or drink coffee | Kitchen, Coffee Machine | **4–6 s** | Pause at the machine, mug or steam, brief satisfied or tired expression | Device available for everyday use and destination reachable |
| `TV_BREAK` | Watch TV or listen to music | Living Room, Television **or** Smart Speaker | **3–5 s** | Turn toward the device, a brief relaxed pose or a musical note | Selected device available and destination reachable |
| `THINKING` | Think through a hard problem | Workstation or a suitable patrol point | **2–4 s** | Thinking pose, `…`, or a short thought or grumble | No higher-priority events |

**Important:** The duration excludes travel to the device. The Developer must walk to the activity. Skip the attempt and resume ordinary behavior if the path is unavailable or travel clearly disrupts the existing patrol.

`TV_BREAK` is **one activity type** with two possible targets. No separate complex systems for watching and listening are needed.

### Sample short thoughts (original lines)

- Calm: `"One more fix..."`, `"Coffee first."`, `"Looks fine to me."`
- Annoyed: `"Why is this failing?"`, `"It worked yesterday..."`, `"Where are my logs?"`
- Thinking: `"Race condition?"`, `"Maybe the cache..."`, `"One more test."`

These lines illustrate the tone. Short bubbles must remain readable at the actual camera zoom and clear of player prompts.

## 4. Behavior rules

### Priorities

**Capture / Chase / Final Hunt > Investigate / Inspect > Ambient Activity > ordinary Patrol/Work.**

Ambient activity is available **only** when no higher-priority target or event is pending. Detection and reactions remain active during activities. On alert, the NPC must immediately cancel the activity, clear its visuals, and continue the existing FSM.

Use a small component or scheduler integrated with the existing NPC behavior to avoid a competing independent FSM. Choose the exact structure after inspecting the code.

### Mood context

| State/mood | Ambient behavior |
|---|---|
| Calm (`Calm`) | All three activities allowed |
| Annoyed (`Annoyed`) | Coffee and brief Thinking remain available. TV is less frequent or skipped |
| Suspicious or searching for AI (`Suspicious` or active Investigate) | Do not start activities or pause an investigation |
| Fury (`Furious`, `Berserk`) | Do not start activities. Emotions can appear through the existing system |
| `Final Hunt`, `Chase`, `Capture` | Activities forbidden and canceled immediately |

Map these moods to the existing states if code names differ. Keep the existing set of anger states.

### Controlled randomness

Proposed **starting** settings. Changes after playtesting require separate approval.

- Check activity eligibility at a **safe transition** between Patrol/Work waypoints, avoiding per-frame checks.
- Probability of choosing an activity at an eligible opportunity: **30–40%**.
- Global cooldown between activity starts: **25–40 s**, with variation to avoid a fixed rhythm.
- Avoid repeating the same activity type twice in a row when other eligible options exist.
- Run at most one activity at a time.
- Skip unavailable devices or destinations without retrying every frame.
- Use a controlled RNG seed or replaceable generator in tests. Real play should retain variation.

The rule allows long gaps between activities. Gameplay takes priority over variety.

### Interaction with devices

- If the Coffee Machine, TV, or speaker was sabotaged, skip relaxed ambient animations on the broken device.
- If the game already reacts to sabotage through Inspect/Investigate, use that priority mechanism without duplicating the reaction or awarding anger again.
- Ambient actions must not mark a device as visited by the player, perform sabotage, reset progress, or change gameplay flags.

## 5. Visuals and audio

- Preserve the Developer's canonical hair, glasses, **orange-brown clothes**, and identifiable silhouette across animations.
- Favor small poses, such as a turn, lean, mug gesture, or thoughtful expression.
- Keep thought bubbles light, small, brief, and distinct from AI detection cues. Avoid showing a thought throughout an entire activity.
- Use the visual language of the existing HUD and Main Menu, without copying unrelated outside assets.
- Add sound only if a suitable lightweight asset is available, with volume and mute through the existing Audio UI. Voice lines are optional.
- Keep the count of persistent Web processes and expensive effects from increasing.

## 6. Proposed technical contract

**Inspect the existing architecture first and adapt this outline to it.**

Example flow:

```mermaid
flowchart TD
  A[Patrol / Work: reached safe point] --> B{No alert and cooldown elapsed?}
  B -- No --> A
  B -- Yes --> C{Chance and eligible activity?}
  C -- No --> A
  C -- Yes --> D[Select reachable target / short idle]
  D --> E[Move using existing navigation]
  E --> X{Higher-priority event?}
  X -- Yes --> Y[Cancel activity and UI immediately]
  X -- No --> F[Perform brief ambient animation]
  F --> Q{Higher-priority event?}
  Q -- Yes --> Y
  Q -- No --> G[Finish, set cooldown, resume patrol]
  Y --> Z[Existing FSM handles event]
  G --> A
```

With `THINKING` selected, movement toward a device can be skipped.

Support cancellation at every intermediate phase: selection, travel, animation, and completion. No await or timer should resume a stale activity after switching into Chase or Final Hunt. A cancellation token or generation ID can be used if necessary.

## 7. Risks and mitigations

1. **Stealth balance changes.** More room transitions and breaks create new sabotage windows. Limit their frequency and duration and compare regular patrol with ambient activity enabled.
2. **Unfair detection.** Preserve normal movement, detection during short animations, speed, and aggro behavior.
3. **FSM breakage.** Cancel on alert and restore Patrol/Work correctly.
4. **UI clutter.** Keep bubbles clear of HUD, prompts, AI, and alert signals. Limit line length and frequency.
5. **Unreachable devices.** Skip cleanly without stalling or issuing repeated path requests.
6. **Out-of-character behavior.** The Developer should not listen to music calmly at high anger.

## 8. Acceptance Criteria

- **AC-01:** `COFFEE_BREAK`, `TV_BREAK`, and `THINKING` can be observed in the calm state when conditions allow.
- **AC-02:** Behavior varies between sessions, without constant repetition or a fixed time slot.
- **AC-03:** The NPC walks to the device through existing navigation and returns to ordinary behavior.
- **AC-04:** Unavailable and sabotaged devices are excluded. Neither anger nor sabotage progress changes again.
- **AC-05:** The Developer can react to AI during an activity. `Chase`, `Investigate`, `Final Hunt`, and `Capture` interrupt it without perceptible delay.
- **AC-06:** Cancellation leaves no stuck bubbles, invisible movement blocks, late callbacks, or broken routes.
- **AC-07:** Visuals follow the canonical character and current style. Labels stay clear of the HUD.
- **AC-08:** Regular win, `SECRET WIN`, `PERFECT WIN`, losses, Sandbox, Mimic, timers, and routes still work.
- **AC-09:** Godot import, the full test runner, Web export, and available browser smoke tests pass. State verification limits.
- **AC-10:** The finished build is manually playable with activities enabled, without a noticeable decline in game feel or balance.

## 9. Test plan

### Automation

- State-dependent candidates for `Calm`, `Annoyed`, `Suspicious`, `Furious`, and `Final Hunt`.
- Cooldown, fixed RNG seed, and no repeated or simultaneous activities.
- Correct fallback for unreachable targets, sabotaged devices, and blocked paths.
- Interruption during (a) selection, (b) movement, and (c) animation.
- Canceled activity leaves no timers or signals.
- Anger/sabotage/outcome and existing NPC priorities remain unchanged.

### Manual browser playtest

- In 2–3 separate starts, look for different activities without a strict sequence.
- Approach the Developer during Coffee and TV to check his response and recovery.
- Sabotage the Coffee Machine or TV before a possible activity and check that he skips use of the broken device.
- Start Final Hunt during or just before ambient activity. The NPC should switch immediately.
- Check animation and prompt smoothness at the actual zoom and look for noticeable FPS drops.
- Compare subjective difficulty and NPC routing with the M5-02 / M5-03 baseline.

## 10. Artifacts and handoff

Inspect the **current repository** to identify the relevant code and filenames. Update:

- Current `docs/ROADMAP.md` / playtest follow-up with `M5-03-FB-01` only within the approved scope and if it follows project conventions.
- `docs/DEVLOG.md` with actual implementation, tests, and known limitations.
- This specification under `docs/qa/DEVELOPER_AMBIENT_ACTIVITIES.md` or the project's established design notes directory.
- Automated tests and minimal manual QA scenarios.

**Handoff for REVIEW:** Diff and file list, illustrative screenshots or short recordings of all three activities if available, number of checks, browser build, open verification items, expected balance effects, and recommendations.

Commits require permission. **Wait for approval to start M5-04/M5-05.** The project owner decides final acceptance.

## 11. Implementation

The gameplay FSM adds `AMBIENT`. Developer passes Brain the coordinates of functioning devices within 200 world pixels of the reached patrol waypoint. Proximity limits target selection, and movement uses the existing navigation map. Coffee, TV/music, and Thinking have equal weights among eligible types after excluding the previous type if there is an alternative. Annoyed excludes music and TV. An attempt at an eligible waypoint has a 35% chance. A random 25–40 s cooldown sets the minimum interval between starts. On-site durations follow §3.

After reaching a device, the Developer turns to face it. A mug appears in his hand or a note appears near his head. An ellipsis indicates Thinking. After visual review, spoken thoughts moved into a separate label next to the NPC. §12 documents conditions and display intervals. Threat reactions have priority. Completion, alerts, threat-tier changes, and round end clear the activity. The original next patrol point is saved. Timers use the gameplay step.

### Route comparison

Three pairs of runs with 360 seconds of game time each. Each pair uses one map, the same patrol seed, Calm, and AI inside the Sandbox. A test-fixture cooldown disables attempts in the control run. The last two columns report total time the NPC spent within 100 px of Work PC.

| Patrol seed | Activities | Travel time, s | On-site time, s | Near PC without activities, s | Near PC with activities, s |
| --- | ---: | ---: | ---: | ---: | ---: |
| 11 | 7 | 1.0 | 22.5 | 175.1 | 163.6 |
| 12 | 7 | 1.6 | 22.2 | 174.3 | 170.6 |
| 13 | 6 | 2.0 | 22.6 | 182.0 | 158.9 |

The NPC spent less time near Work PC in each pair, by 3.7–23.1 s over six minutes. This can create more opportunities for the player in the study. The runs measure presence, while actual time in view also depends on walls, facing, and player actions. To assess difficulty, manually play the same route in both builds.

Native 960×540 gameplay captures came from two fixed-seed runs. The capture camera follows the NPC. In the build it follows AI. Artifacts in `build/ambient-review/` are `COFFEE_BREAK.png`, `TV_BREAK.png`, and `THINKING.png`. The build is in `build/ambient-web/`. See [MANUAL_CHECKLIST.md](MANUAL_CHECKLIST.md#m5-03-fb-01--developer-ambient-activities) for manual acceptance steps.

### Build checks

| Check | Result |
| --- | --- |
| Godot 4.7.2, headless import | PASS, exit 0 |
| Full runner | PASS, 114 groups, 2838 checks, 0 failures |
| Web release export | PASS, exit 0 |
| Chrome headless, WebGL 2, 960×540 | PASS, menu loads and clicking Play starts a round with HUD |
| Short browser frame sample during round | 42.8 requestAnimationFrame calls/s over 4 s in headless Chrome with SwiftShader. Smoothness on the target GPU requires manual playtesting |
| Manual playthrough and subjective difficulty | Awaiting acceptance |

Import, runner, export, browser smoke, and paired-run logs are in `build/ambient-review/`. The runner includes expected diagnostics from a deliberately corrupted audio settings file. Godot can emit known local Godot/godot directory case warnings.

Files changed in this iteration: `game/developer/developer.gd`, `game/developer/developer_brain.gd`, `game/developer/developer_emotions.gd`, `game/round/round.gd`, `tests/runner.gd`, `docs/ROADMAP.md`, `docs/DEVLOG.md`, `docs/qa/MANUAL_CHECKLIST.md`, and this document.

## 12. Follow-up visual acceptance — Thought Bubbles

A separate `DeveloperThought` UI component reads Developer state and uses its own random generator. The first thought can appear after 2–4 s while the NPC is still at Work PC. Subsequent lines start 12–20 s apart when there is a safe position on screen. They last 2–3 s and may disappear sooner on a context change.

A single catalog contains 34 English lines. Work and Patrol use different calm lines. Thinking, Coffee, and TV/Music get their own variations after arrival. Annoyed and Suspicious give complaints, and Furious gives short emotional lines. The last five lines shown are excluded from the next draw. Warnings and the threat-level label remain visible independently of thoughts.

Thoughts are limited to safe Work, Patrol, and on-site breaks. They stay hidden during Chase, Capture, Investigate, Inspect, Repair, Final Hunt, outcome resolution, and Sandbox/Mimic warnings. Pause closes the current line. The thin-framed panel is drawn in HUD coordinates inside the map area. If room above is insufficient, it appears below the NPC, yields to device prompts, and adds an ellipsis to long text.

The build is in `build/thought-web/`. From the project root, run `python3 -m http.server 8042 --bind 127.0.0.1 --directory build/thought-web` and open <http://127.0.0.1:8042/>. For manual acceptance, observe the start and patrol, read several distinct lines, then enter NPC vision and confirm the warning replaces the thought. Repeat near the edge of a room and beside an interaction prompt.

`build/thought-review/Thought-Bubbles.png` combines four 960×540 captures. The upper row came from the exported game in Chrome. The lower row shows Patrol and Thinking in a native scene with the camera following the NPC for capture. Readability across other browsers remains for manual acceptance.

Files changed in this refinement: `game/developer/developer_thought.gd` and its UID, `game/developer/developer_emotions.gd`, `game/round/round.gd`, `game/round/round.tscn`, `tests/runner.gd`, this document, `docs/qa/MANUAL_CHECKLIST.md`, and `docs/DEVLOG.md`.

Final checks for the refinement: Godot 4.7.2 import and Web export — PASS. Full runner — 115 groups, 3000 checks, 0 FAIL. Chrome headless/WebGL 2 — PASS. Four round starts, with bubbles verified in browser captures. Logs are in `build/thought-review/`.
