# AI from Hell — Development Roadmap

[Original in Russian](ROADMAP.ru.md)

| Field | Value |
| --- | --- |
| Version | 0.2.0 |
| Status | Approved |
| References | [GDD v0.3.0](GDD.md), [MVP v0.1.0](MVP.md), [Architecture v0.1.0](ARCHITECTURE.md) |
| Category | Category 3 — Event Mini Game |
| Platform | Web / itch.io |

## 1. Goal and planning rules

Release a complete browser mini-game covering all P0 requirements in the MVP and submit it to the Cloud9 × JetBrains Hackathon. Each milestone produces a verifiable build. Development proceeds in vertical slices from player action to observable result.

- GDD defines the game rules. MVP defines scope and acceptance criteria. ARCHITECTURE defines technical boundaries. ROADMAP defines implementation order, dependencies, and milestone completion criteria.
- P0 takes priority over graphical improvements and P1 extensions. Changes to approved requirements need separate approval.
- Use temporary assets until the mechanics stabilize. Create subsystems when needed and avoid general-purpose frameworks.
- A single developer leads the project with the Junie and Codex AI agents. JetBrains Air can organize their work. Agents perform most implementation, automated checks, and build preparation. The project owner makes game and architecture decisions, playtests builds, describes defects, and accepts results. The plan has no calendar deadlines, duration estimates, or mandatory waits between milestones.
- Every task has a stable ID, dependencies, and a verifiable result. A task is complete after verification, and a milestone after its Gate passes.
- `AC-xx` refers to acceptance criteria under the corresponding MVP requirement. MVP.md retains the full AC numbering. E2E references point to MVP §6.

## 2. Milestones and gates

Advance when dependencies are satisfied and the Gate passes. Several milestones may follow one another without waiting. Independent tasks in later milestones may start early if they leave current acceptance work unimpeded.

| Milestone | Gate |
| --- | --- |
| M0 — Walking Skeleton | First browser build with working controls |
| M1 — Graybox | House, escape, and device interaction |
| M2 — Core Loop | Playable loop with a standard win and capture |
| M3 — Vertical Slice | Full integration of rules and timers on temporary content |
| M4 — Feature Complete | All P0 features, including all content and five outcomes |
| M5 — Release Candidate | Acceptance, balance, browser checks, and RC |
| M6 — Release | Public game and submitted entry |

```mermaid
flowchart LR
    M0[Walking Skeleton] --> M1[Graybox]
    M1 --> M2[Core Loop]
    M2 --> M3[Vertical Slice]
    M3 --> M4[Feature Complete]
    M4 --> M5[Release Candidate]
    M5 --> M6[Release]
```

The critical path runs through Web export, controls and map, core loop, timer and hiding-place integration, complete content, balance and acceptance, then the public build and submission. Asset preparation, licensing, and entry materials run in parallel without blocking it.

## 3. M0 — Walking Skeleton

**Goal:** Confirm a working Godot / Rider / Web toolchain before developing mechanics.

| ID | Task | Dependencies | Result |
| --- | --- | --- | --- |
| M0-01 | Initialize the project | — | Godot project at the root, stable Godot version and matching export templates pinned in the README, Compatibility renderer, 960×540, 60 Hz, and Git settings per ARCHITECTURE §14 |
| M0-02 | App skeleton and test scene | M0-01 | Runnable scene, temporary controllable character, InputMap per ARCHITECTURE §8, and no diagonal speed boost |
| M0-03 | Headless runner | M0-01 | `tests/runner.gd`, check registration and reporting, nonzero exit on failure, and a minimal movement or pure-rule test |
| M0-04 | First Web export | M0-02 | `Web` preset, threads disabled, startup over local HTTP, and working browser controls |
| M0-05 | Basic CI checks | M0-03, M0-04 | GitHub Actions for import and headless tests, pinned engine version, and local instructions |
| M0-06 | Repository and workflow setup | M0-01 | README, open-source license selected by the owner, AGENTS.md, DEVLOG.md, check list, and agent workflow rules |
| M0-07 | Confirm contest eligibility | — | Current rules, category, eligibility, and publishing access checked. Confirm any eligibility uncertainty with the organizer before submission |

**Gate M0:**

- [x] The project opens in Godot and Rider with the pinned version.
- [x] The headless runner reports success and failure correctly.
- [x] The Web build runs over HTTP and responds to keyboard controls.
- [x] The README has reproducible run and check commands. CI passes or the local equivalent passes and the CI blocker is documented.

**MVP references:** AC-02.1, AC-11.1 (early check), and tooling in ARCHITECTURE §13–14. Eligibility applies to entering the contest. Game development can proceed independently.

## 4. M1 — Graybox

**Goal:** Build a spatial prototype in which the player leaves the cell and moves freely through the house.

| ID | Task | Dependencies | Result |
| --- | --- | --- | --- |
| M1-01 | Graybox House | M0-02 | Four placeholder zones, walls, furniture, open passages, a loop route, fixed camera, and placement points |
| M1-02 | AIAgent and physics | M1-01 | CharacterBody2D, normalized movement, collision layers, and verifiable exit points |
| M1-03 | Interaction targeting | M1-02 | Nearest valid target selection, highlighting, E/Space input intents, and a contextual prompt |
| M1-04 | Sandbox start and escape | M1-03 | Initial In Sandbox state, deliberate exit with E, and unavailable actions blocked |
| M1-05 | Basic device | M1-03 | Reusable Device scene, minimal definition Resource, and an interactive test object with feedback |
| M1-06 | Navigation geometry and map checks | M1-01, M1-02 | NavigationRegion2D, NPC route that respects walls, and checks for room reachability and an alternate return route |

**Gate M1:**

- [x] The player starts in Sandbox, leaves, moves through all four placeholder zones, and interacts with the test device.
- [x] Movement and collisions are predictable and room transitions are continuous.
- [x] All zones and the return route fit on screen. Furniture leaves entry and exit points clear.
- [x] Navigation is verified with test movement, and a working Graybox build is retained.

**MVP references:** AC-01.1–01.3 (geometry), AC-02.1–02.2, AC-03.1, and AC-07.5 (navigation). The full device and sabotage catalog comes in M4.

## 5. M2 — Core Loop

**Goal:** Deliver the first complete loop from escape to a standard win or capture.

| ID | Task | Dependencies | Result |
| --- | --- | --- | --- |
| M2-01 | RoundController and pure rules | M1-04, M0-03 | Round, RoundRules, RoundClock, round phases, one gameplay tick, clean state on restart, and a testable outcome contract |
| M2-02 | Sabotage and temporary catalog | M1-05, M2-01 | Hold E, progress, cancellation, one-time credit, and effects. A reduced test catalog can reach 100% |
| M2-03 | AngerMeter and standard win | M2-02 | Anger gain, 100% threshold, return to Sandbox for a standard win, and no duplicate credit |
| M2-04 | Basic Developer NPC | M1-06, M2-01 | DeveloperBrain, CharacterBody2D, NavigationAgent2D, Work/Patrol, and movement toward a target |
| M2-05 | Perception, Chase, Capture | M2-04 | Vision cone, occlusion, detection delay, chase, last known position, and capture |
| M2-06 | Basic Mimic | M1-05, M2-05 | Enter and exit, concealment from direct sight, and inspection of a witnessed hiding place on a test device |
| M2-07 | Basic HUD and results | M2-03, M2-05, M2-06 | Anger and contextual prompts, standard win and capture, and working Restart |

M2 allows a temporary catalog and test balance alongside the release Resources. Track simplified Sandbox, Mimic, and deadline rules as open M3 requirements. Full AC remain pending.

**Gate M2:**

- [x] Both a standard win and capture can be reproduced in the same build.
- [x] Sabotage grants anger once and supports cancellation.
- [x] The NPC sees the agent according to vision rules, cannot capture through walls, and can be evaded.
- [x] Restart creates a new Round and tests for the new rules pass.

**MVP references:** Core parts of MVP-02–08 and early E2E-01, E2E-03, E2E-04, and E2E-11. Full acceptance of those scenarios uses release content.

## 6. M3 — Vertical Slice

**Goal:** Integrate all game rules on test content and address the risks of state races, timers, and NPC behavior before adding the full set of devices.

| ID | Task | Dependencies | Result |
| --- | --- | --- | --- |
| M3-01 | Complete Sandbox rules | M2-01, M2-06 | 30 s limit, 5 s warning, 10 s cooldown, deterministic forced relocation and fallback, and preserved progress |
| M3-02 | Complete Mimic rules | M2-06 | Suspicion, warning at 50%, inspection request at 100%, decay and state persistence, 15 s limit, 3 s cooldown, and a 2 s warning |
| M3-03 | Noise and NPC tasks | M2-05, M3-02 | Investigate/Inspect, noise radii, event priority and freshness, 1 s inspection, and no knowledge of the hidden AI's location |
| M3-04 | DifficultyProfile | M2-03, M3-03 | Five anger levels and speed, vision, and patrol settings per GDD, stored in Resources |
| M3-05 | Session Timer / Final Hunt | M3-01, M3-02, M3-04 | Hidden 360 s timer, visible 25 s timer at the first crossing of 100%, and Berserk with an immediate 5 s Mimic limit and ×2 suspicion gain |
| M3-06 | RoundRules and five outcomes | M3-05 | Verifiable AI_WINS, PERFECT_WIN, AGENT_CAPTURED, EMERGENCY_CONTAINMENT, and SESSION_EXPIRED, with priorities per ARCHITECTURE §11.3 |
| M3-07 | HUD and pause | M3-05, M3-06 | All gameplay indicators and a Sandbox highlight, with no explicit final prompt or global countdown. Pause preserves counters |
| M3-08 | Integration regressions | M3-01–M3-07 | Tests for entering Berserk while inside a device, conflicting outcomes, relocation, inspection, one-time credit, pause, and restart |
| M3-09 | Web smoke and slice playtest | M3-08 | Stable browser build, playthrough, and a list of readability and balance issues |

**Gate M3:**

Playtest adjustment on 2026-12-05 for M2-04/M3-04: The owner approved shortening the wait before the first patrol to 5 s and keeping subsequent intervals (AC-07.1). Implementation and regression checks were handed over in REVIEW. Checks and the build were not run.

Playtest follow-up on 2026-12-05 for M3-03/M3-04: The owner approved repeating noise events from noisy malfunctions until repair and shuffling distinct hand-authored patrol points without repeats between routes (AC-07.7/07.8). Implementation was handed over in REVIEW. The new checks and build were not run. The follow-up has separate acceptance and leaves the existing Gate status unchanged.

- [x] All five outcomes are reachable on temporary content or controlled test configurations.
- [x] Deadline, capture, and win priorities match ARCHITECTURE §11.3, and the outcome is set once.
- [x] All limits, cooldowns, suspicion, noise, and the reduced Mimic limit work together.
- [x] Pause freezes every game counter, and restart resets them.
- [x] E2E-03–10 and the ARCHITECTURE §13 regressions pass within the implemented slice, with no real 360 s wait in automated tests.

**MVP references:** MVP-03–08, HUD from MVP-09, and E2E-03–10. Full playthroughs of E2E-01–02 with release content are confirmed in M4–M5.

## 7. M4 — Feature Complete

**Goal:** Bring the prototype to the full P0 scope with existing mechanics.

| ID | Task | Dependencies | Result |
| --- | --- | --- | --- |
| M4-01 | Final layout | M3-09 | All four zones, device and NPC waypoint placement, verified visibility, navigation, and loop route |
| M4-02 | Complete sabotage catalog | M3-08, M4-01 | 8 standard actions and the router secret, effects, noise, and anger values per MVP-04, with Disco Lights on Smart Light |
| M4-03 | Complete Mimic catalog | M3-08, M4-01 | 5 stationary hiding places with their own parameters, anomalies, valid exits, and inspections |
| M4-04 | Gameplay art | M4-01 | 32×32 pixel art, characters, Sandbox, props, readable effects and indicators, and documented licenses |
| M4-05 | Main Menu, How to Play, Credits | M2-07, M4-04 | Original illustrated splash art, Play, `?`, Credits, and sound button |
| M4-06 | Tutorial and five result screens | M3-07, M4-02, M4-03 | Contextual teaching without giving away the ending, GDD messages, distinct outcomes and statistics, and Restart/Main Menu |
| M4-07 | AudioController / Audio Settings | M3-07, M4-05 | Separate Music/SFX, ConfigFile, persistent settings, menu and pause access, music and mandatory SFX, and NPC noise independent of the audio mix |
| M4-08 | Full P0 integration | M4-01–M4-07 | Release Resources without temporary configurations, first standard and perfect playthroughs, all outcomes, and a browser build |

**M4-07: REVIEW (2026-12-02).** AudioController, original Music/SFX, ConfigFile, Main Menu/Pause settings, and regression tests are integrated. The Web build is at `build/web/index.html`. DEV-037 in DEVLOG records checks and limitations. The owner's audio assessment is pending. The Gate has yet to be accepted.

**Gate M4:**

- [ ] All P0 subsystems are implemented. The 8 standard sabotages have a 115% potential with a 100% cap, the secret raises the result to 115%, and 5 hiding places are available.
- [ ] A standard win without all eight actions and a perfect win with the router secret are possible using release parameters.
- [ ] All three losses and both wins have distinct screens and restart the round correctly.
- [ ] Menu, tutorial, HUD, graphics, basic audio, and settings are present. The game runs without a backend.
- [ ] Features are frozen, with open defects and check results carried into M5.

**MVP references:** All of MVP-01–10, plus the runnable Web build in MVP-11. Publishing comes in M6.

## 8. M5 — Release Candidate

**Goal:** Confirm that the completed P0 scope is ready for release.

| ID | Task | Dependencies | Result |
| --- | --- | --- | --- |
| M5-01 | Full AC and E2E matrix | M4-08 | All AC-01–10, AC-11.1/11.2/11.4, and E2E-01–12 pass. The published build is checked in M6 |
| M5-02 | Balance and gameplay routes | M4-08 | Two distinct standard win routes, at least one perfect route with the router secret during Final Hunt, return within 25 s from every room, and timing parameters checked |
| M5-03 | New player testing | M4-08 | Attempts without the owner's help, times, results, causes of confusion, and checks that Sandbox is recognizable and the session is short enough for a booth |
| M5-03-FB-01 | Developer Ambient Activities | M5-03 | Approved UX improvement from player feedback. Coffee, TV/music, and thinking during calm patrol. [Specification and acceptance](qa/DEVELOPER_AMBIENT_ACTIVITIES.md), DONE |
| M5-04 | Fixes and repeat acceptance | M5-01–M5-03 | Critical issues fixed, affected AC and E2E re-run, and approved changes synchronized with GDD |
| M5-05 | Release Web build | M5-04 | Current desktop Chrome/Firefox/Safari checked on available platforms for input, pause, audio, settings persistence, scaling, and restart. [Matrix and regression](qa/M5_05_BROWSER_REGRESSION.md), DONE, accepted with limitation WEB-01 |
| M5-06 | Repository and release materials | M4-08, M5-04 | README with installation and run instructions, licenses and Credits, ZIP with index.html at the root, itch.io and Devpost drafts, and a draft video script. [ZIP and itch.io acceptance](release/RELEASE_CHECKLIST.md), REVIEW |

Automate timer expiration checks with shortened configurations or controlled delta. M5 adds manual checks with release values. Record problems with the hidden six-minute limit and Final Hunt timer from actual playthroughs. Changes to existing rules require approval.

**Gate M5:**

- [ ] All P0 requirements, AC, E2E, and balance checks that apply to the local build pass.
- [ ] No known defect blocks launch, controls, a playthrough, any outcome, or restart.
- [ ] Browser versions and actual results are recorded. Unavailable platforms are recorded as untested.
- [ ] The RC is built from a clean revision and contains no test bypasses or resources that interfere with gameplay.
- [ ] Licenses, archive, and draft materials are ready, and remaining publication criteria are listed for M6.

## 9. M6 — Release

**Goal:** Publish the game and complete the contest submission.

| ID | Task | Dependencies | Result |
| --- | --- | --- | --- |
| M6-01 | Publish on itch.io | M5-05, M5-06 | Publicly accessible Web page, English description, controls, screenshots, and Credits |
| M6-02 | Verify the public build | M6-01 | AC-11.3 and E2E-13, full round and restart from an independent browser session, and README link |
| M6-03 | Publish the source code | M5-06, M6-02 | Repository accessible without sign-in, source and required assets, open-source LICENSE at the root, and reproducible instructions |
| M6-04 | Demo video | M6-02 | Public YouTube video under 3 minutes showing the working game, using permitted material and English text or translation |
| M6-05 | Description and methodology | M6-02, M6-03 | English description, role of JetBrains tools, approach, value of the short booth experience, and links to the game and repository |
| M6-06 | Best AI-Powered Workflow Story | M6-05 | Optional `AI_SHOWCASE.md` with a direct public link and actual examples of Rider/Air/Junie use, without invented metrics |
| M6-07 | Devpost submission | M0-07, M6-03–M6-05 | Category 3 — Event Mini Game, all required fields and links, video and methodology, M6-06 if ready, and submission confirmation |
| M6-08 | Record the release | M6-02, M6-03 | Git tag `v0.1.0` or the agreed game version, associated commit/build, final DEVLOG, and completed Definition of Done |

**Gate M6:**

- [ ] The game is freely accessible to judges and passes final smoke testing on itch.io.
- [ ] Actual checks cover all AC and E2E in MVP.
- [ ] The public repository, all links, and English materials are accessible without signing in.
- [ ] The Devpost entry was submitted before the official deadline with eligibility confirmed, and submission confirmation is retained.
- [ ] If eligibility is unconfirmed or submission is impossible, the standalone itch.io release remains in place and the contest milestone is recorded as blocked.

The public build stays available at least through the judging period under the official rules. After submission, make only changes that the contest rules allow in the submitted version. Fixes for blocking defects must also comply. Repeat affected checks and synchronize links and version when updating the build.

## 10. Cross-milestone tasks

| ID | Task | When | Result |
| --- | --- | --- | --- |
| X-01 | DEVLOG and evidence of the AI workflow | M0–M6 | For significant slices, record the task, tool, changes, review, test result, and commit. Retain examples for the bonus category |
| X-02 | Asset licenses | Whenever adding a resource | Source, creator, license, attribution, and permission to publish and include in the public repository. Replace questionable assets |
| X-03 | Art and audio | M1–M4 | Select or create original assets alongside mechanics and replace temporary graphics after M3 |
| X-04 | CI and regressions | M0–M6 | Import and headless runner on every change. Web export at gates, or run checks locally if CI fails |
| X-05 | Presentation materials | M2–M6 | Screenshots and clips from actual builds, short description of the solution, and a workflow demo. Final video at RC or release |

Keep promo codes, API keys, personal data, and private context out of AI Showcase materials. Publish `.idea`, `.junie`, and `.air` settings only after checking them against the local-file requirements in ARCHITECTURE §14. Organizers encourage publishing them and make it optional.

## 11. Workflow and progress checks

Development proceeds in short implementation and playtest iterations. Track progress by verified changes and playable slices.

### 11.1. Responsibilities

| Participant | Responsibility |
| --- | --- |
| Project owner | Priorities, game and architectural decisions, manual testing of builds, defect descriptions, acceptance, and publication |
| Junie / Codex | Task implementation, tests, defect fixes, technical review, runnable builds, and reporting |
| JetBrains Air | Organizing and coordinating agent tasks when needed |

Junie and Codex can fill the same roles. Assign one primary agent per task. Another can review independently or implement a task with no file conflicts. The project owner can review the diff and accepts the result, with no requirement to write code or perform line-by-line review of every change. Changes to approved requirements and architectural boundaries require the owner's decision.

### 11.2. Development iteration

1. Pick a task or small group of related tasks with satisfied dependencies. Give the agent the ID, AC references, context, constraints, and expected result. See `../AGENTS.md` for detailed delegation rules.
2. The agent implements the change, runs import, headless tests, and applicable checks, then reviews the diff. A second agent can review independently if needed.
3. The agent provides a verifiable result. For gameplay changes, provide a runnable build or scene and launch instructions. For internal changes, provide a test report. For a significant playable slice or any Gate, provide a browser build or document the export blocker.
4. The agent reports the changes, command or build path, check results, manual scenarios, and known limitations. List checks that did not run.
5. The project owner tests the build and either accepts it or describes the defects. The agent reproduces and fixes them, adds regression checks where applicable, and submits a new build.
6. On acceptance, record the task status, associated commit, and a DEVLOG entry where appropriate. Start the next available task as soon as its dependencies are satisfied.

Independent work such as assets, tests, documentation, and separate subsystems can proceed in parallel. Coordinate explicitly before editing the same scenes, Resources, or contracts. Run a shared smoke test after integrating parallel changes. Blocking defects prevent the related Gate from passing. Independent work can continue.

Task statuses are `TODO`, `IN PROGRESS`, `REVIEW`, `DONE`, and `BLOCKED`. `DONE` requires the owner's acceptance after the applicable checks. At the end of a milestone, update the Gate checklist and retain the verified revision. Accept milestones in dependency order. Use atomic or small logically related commits to make changes reproducible.

### 11.3. Build feedback

Report defects in GitHub Issues or give them to the agent in the same working context with the task ID. Describe the observed behavior. The agent diagnoses the problem and finds its cause.

```markdown
### BUG — Short title
- Build / commit: if known
- Related task: if known
- Steps to reproduce:
- Expected behavior:
- Actual behavior:
- Screenshot / video / log: if available
```

Defects that block launch, controls, a playthrough, outcome resolution, or restart are blocking, as are violations of mandatory P0 rules that prevent acceptance. Fix these before the related Gate. The project owner records and prioritizes other defects. Fixes that leave current acceptance unblocked can proceed in parallel.

### Task Definition of Done

- [ ] The task meets its requirement and complies with GDD, MVP, and ARCHITECTURE.
- [ ] Code and scenes pass technical checks and contain no unnecessary dependencies or unused stubs.
- [ ] Tests cover new deterministic rules and existing tests pass.
- [ ] Changes to the player experience have a runnable build or scene and the project owner has checked the scenario. Internal changes have results for applicable automated checks.
- [ ] Actual results, known limitations, and the associated commit are recorded, and relevant docs are updated.
- [ ] The project owner accepted the result. Agents hand off their work for acceptance.

## 12. Risk and priority management

| Risk | Mitigation | Decision point |
| --- | --- | --- |
| Web export or browser limitations | Test in M0, use single-threaded Compatibility export, and repeat smoke tests | M0 before mechanics, M3 before content |
| NPC is too complex or unfair | Simple FSM, explicit priorities, visual cues, navigation and inspection tests | M2–M3 |
| Timer and state conflicts | Single tick, RoundRules, and headless regressions with controlled delta | M3 |
| Perfect Win is unreachable or the ending is unclear | Check routes and parameters and test with new players. Get approval for adjustments | Preliminary in M3, final in M5 |
| Asset production delays mechanics | Graybox, limited catalog, original or permitted ready-made resources | M3–M4 |
| Backlog of untested builds and defects | Limit slices in acceptance at once. Fix blockers first while independent work proceeds in parallel | Each Gate |
| Conflicts between parallel agent changes | Assign one owner per file, use small tasks, check contracts, and run integration smoke testing | Each slice |
| Missing the official contest deadline | Check the external deadline in Official Rules. Drop P1 and reduce visual complexity while retaining P0 | Each Gate |
| Contest ineligibility or publishing access unavailable | Check eligibility and platform access ahead of time. Request written clarification if needed | M0, then again before M6 |
| Late preparation of the submission | Keep DEVLOG from the first milestone, draft in M5, and submit once M6 is ready and before the official deadline | M5–M6 |

If release or contest submission is at risk, first drop P1 and decorative improvements. Then reduce implementation complexity and asset variants within P0. If a mandatory P0 requirement is at risk, seek a separate scope decision from the owner and update GDD/MVP. Failed checks and gates stay open.

## 13. P1 backlog after P0

| ID | Feature | Condition |
| --- | --- | --- |
| EXT-01 | Mobile Mimic (robot vacuum) | Preserves navigation, hiding places, and the final route |
| EXT-02 | Additional animations, effects, and dynamic music | Basic graphics and audio have been accepted |
| EXT-03 | Additional dialogue lines | Leave mandatory player cues clear |
| EXT-04 | Local high scores | Work without a backend and follow the rules for both win types |
| EXT-05 | Additional sabotages | Require agreement on their effect on 115% anger and win conditions |

P1 is outside the critical path and starts after M5 passes. Once P0 is complete and M5 passes, the owner can approve individual P1 tasks if they leave the release and submission stable. Repeat acceptance for requirements affected by an accepted extension. Plan extensions separately after M6.

## 14. Contest submission requirements

Sources are the [current 2026 hackathon page](https://cloud9.devpost.com/) and [Official Rules](https://cloud9.devpost.com/rules). Use the current contest rules. Check the official deadline and judging period in those sources before submitting. These are external constraints; milestones follow the development plan.

- [ ] Confirm eligibility under section 3 of Official Rules and get clarification from the organizer if in doubt. Registration and licenses alone do not guarantee eligibility.
- [ ] Enter Event Mini Game (Category 3) with a working game designed for a short booth session.
- [ ] Use at least one JetBrains tool and describe how it was used. GRID is optional for this category.
- [ ] Provide a public GitHub repository with an open-source license at the root, source code, required assets, and run instructions.
- [ ] Provide an itch.io browser build that judges can access for free through the end of the judging period.
- [ ] Provide an English project description and methodology, with instructions and other materials in English or accompanied by a translation.
- [ ] Provide a public YouTube video under three minutes showing the working game and using only permitted materials.
- [ ] Fill out all required submission form fields and send the entry before the official deadline.
- [ ] Optionally provide a direct AI Showcase URL for Best AI-Powered Workflow Story.

The organizer determines eligibility. If submission is impossible, the standalone game release remains the primary goal.

## 15. Project milestones

- [ ] Pre-production: GDD, MVP, ARCHITECTURE, ROADMAP, AGENTS, and the initial DEVLOG are ready.
- [ ] M0 — Walking Skeleton.
- [ ] M1 — Graybox.
- [ ] M2 — Core Loop.
- [ ] M3 — Vertical Slice.
- [ ] M4 — Feature Complete.
- [ ] M5 — Release Candidate.
- [ ] M6 — Release (itch.io).
- [ ] Devpost entry submitted or the reason submission was impossible is recorded separately.

Development completion is confirmed through the Definition of Done in MVP §11 and actual verification of implemented tasks.

### Separate owner experiment: Room camera (2026-12-03)

Status: **REVIEW**. Related to M4-01/M4-04 and MVP-01/09. This is a separate assignment with the existing IDs and no Gate acceptance. Camera2D follows the AI, shows a room plus an adjacent area, and stays within the house in the gameplay frame. The HUD is fixed. The DEV marker locates the off-screen Developer. The configuration is `game/config/experimental_camera.tres`. The full view is available with `follow_enabled = false` and in Git at `e0b1310`. DEVLOG records checks and observed limitations. The README gives the manual scenario and Web launch instructions. Acceptance of the baseline full-view AC-01.3 is separate.

The project owner approved the PERFECT WIN change on 2026-12-03. Implementation and repeat acceptance affect M3-06/07, M4-02/04/06/07/08, and M5-02. The extension was handed over in REVIEW with Gate states unchanged.

### SECRET WIN / PERFECT WIN — Approved extension, 2026-12-08

Related to M3-06, M4-06, and M5-02. Status is REVIEW, with Gate states unchanged. The three wins are AI WINS without the secret, SECRET WIN at 115% with 7/8 standard sabotages and the secret, and PERFECT WIN at 115% with 8/8 and the secret. All require a voluntary return before the deadlines. Rewards, Final Hunt, and the NPC are unchanged. See `docs/qa/SECRET_PERFECT_WIN_REVIEW.md` for the report.
