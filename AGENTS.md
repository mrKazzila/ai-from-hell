# AGENTS.md — AI from Hell

[Original in Russian](AGENTS.ru.md)

Version 0.1.0. Status: Approved.

Shared instructions for Junie, Codex, and agents in JetBrains Air. The project owner makes decisions and playtests builds. Agents implement changes, verify them, and fix defects. AI from Hell is a single-player 2D top-down stealth puzzle game for the web.

## 1. Mandatory rules

- Before changing code, read this file, `README.md` if present, the current task in [ROADMAP](docs/ROADMAP.md), and the relevant sections of [GDD](docs/GDD.md), [MVP](docs/MVP.md), and [ARCHITECTURE](docs/ARCHITECTURE.md). Read any local instructions that apply to the files you will change.
- Implement only the agreed task or the set of tasks explicitly assigned to you. Keep P1 pending until P0 is accepted and stay within the agreed scope.
- Get the project owner's decision before changing approved mechanics, acceptance criteria, balance, or architectural boundaries. Follow the project documentation.
- Make technical choices independently within the task. Bring conflicting requirements, substantial contract changes, and scope expansions to the project owner for a decision. Continue independent work where possible.
- Preserve other contributors' changes. Get permission before publishing code, builds, or contest materials.

## 2. Context and sources of truth

| Document | Responsibility |
| --- | --- |
| `docs/GDD.md` | Game rules, balance values, and UX |
| `docs/MVP.md` | P0/P1, `MVP-xx` requirements, `AC-xx` criteria, and E2E scenarios |
| `docs/ARCHITECTURE.md` | Structure, components, contracts, event order, and testing |
| `docs/ROADMAP.md` | Tasks from `M0-01` onward, dependencies, gates, statuses, and the acceptance process |
| `README.md` | Pinned Godot version and commands to run, test, and build the project |
| `docs/DEVLOG.md` | Actual progress, decisions, results, and agent contributions |

When documents disagree, use each for its stated subject. Identify the conflicting documents and sections, explain the conflict, and propose a resolution. Record the project owner's explicit decision in the relevant specification. Changes to implementation alone do not authorize changes to the specification.

The project owner determines document statuses. A document's acceptance in conversation alone does not authorize changing its recorded status.

## 3. Technology stack

- Use standard Godot 4 without .NET. M0 pins the exact stable version and matching export templates in the README. Engine upgrades require approval.
- Use typed GDScript and native Godot scenes, nodes, signals, and resources with the Compatibility renderer.
- Target desktop browsers with the single-threaded `Web` export. The game must run without a backend or external APIs.
- Use a 60 Hz physics step, a 960 × 540 viewport, 32 × 32 tiles, and nearest-neighbor filtering for pixel art.
- Use GitHub Actions for CI and the native GDScript headless runner without a third-party test framework.
- Use APIs from the pinned Godot version. When in doubt, consult the official documentation for that version. Godot 3 and other versions may use different APIs.

## 4. Architectural constraints

- Organize `game/` by gameplay subsystem and keep scenes beside their scripts. Put assets in `assets/` and tests in `tests/`. Create files as working functionality requires them.
- Compose scenes from small components with explicit dependencies. Keep ECS, DI containers, a global EventBus, Autoload, and general-purpose FSM frameworks out of the architecture.
- `App` owns the application lifecycle and settings. Instantiate a new `Round` for every round with fresh state.
- `RoundController` coordinates the game step and transitions. `RoundRules` determines the outcome. `RoundClock` owns round timers. The NPC, devices, and UI must leave round completion to these components.
- Use typed direct calls for commands and signals for notifications. Access other scenes through explicit dependencies. Avoid arbitrary SceneTree searches and implicit absolute paths between scenes.
- Preserve the component contracts in ARCHITECTURE §6. Check callers before changing public methods, signals, resource formats, or InputMap. Get approval for substantial changes.
- Resources (`.tres`) define devices, sabotage, difficulty, and balance. Store mutable per-round state separately and keep shared resources immutable during play.
- The NPC uses an enum-based FSM, `NavigationRegion2D` / `NavigationAgent2D`, and the approved perception signals. The NPC cannot know the hidden AI's location, teleport, or capture through walls.
- The UI displays state and sends player intent. Game logic owns anger, outcomes, and rules. The audio mix has no effect on noise events the NPC can perceive.
- Get approval before adding an external runtime service, network dependency, plugin, or package.

## 5. Game loop invariants

Check affected rules against the GDD and ARCHITECTURE §11. The specifications govern these constraints.

- The 8 standard one-time sabotages total a potential 115% anger, capped at 100%. The router secret raises anger to 115% after it reaches 100%. First reaching or crossing 100% triggers the 25-second Final Hunt exactly once. Reaching 115% leaves the timer and Berserk difficulty unchanged.
- The global Session Timer runs for 360 seconds from round start and stays hidden. The temporary Sandbox stay lasts 30 seconds, with a 10-second cooldown before re-entry. The GDD specifies exceptions for the initial escape and final return.
- Mimic lasts 15 seconds, with a 3-second cooldown before entering the same device again. Berserk reduces the limit to 5 seconds and doubles suspicion gain. Apply the new limit to time already spent in the device.
- Advance all timers using the same game step and their designated owners. Keep outcome resolution and pause behavior independent of separate `Timer` or `await` calls and visual effects.
- Voluntary entry before the deadlines yields `AI_WINS` at 100% without the secret or `PERFECT_WIN` at 115% after the secret. Entry below 100% provides temporary cover.
- When events occur in the same physics step, use the priority in ARCHITECTURE §11.3: `SESSION_EXPIRED` → `EMERGENCY_CONTAINMENT` → `AGENT_CAPTURED` → `PERFECT_WIN` → `AI_WINS`. Ignore later events once the outcome is set. Entry is safe once RoundController confirms it.
- Pause freezes gameplay counters. Restart creates a clean Round. Music/SFX settings persist between rounds and launches.
- The Final Hunt HUD uses the approved visual cues and leaves the need to return to Sandbox implicit. Keep the Session Timer hidden in the release HUD.
- Use temporary mechanics from early milestones only where ROADMAP allows them. Full AC remain pending until fully met. Keep test configurations out of the release defaults.

## 6. Code and content standards

- Use `snake_case` for files, directories, methods, variables, and signals, `PascalCase` for classes and nodes, and `UPPER_SNAKE_CASE` for constants and enum values.
- Write code, identifiers, code comments, in-game text, and canonical project documentation in English. The `*.ru.md` files preserve the original Russian documentation. Reports to the project owner remain in Russian.
- Type parameters, return values, fields, and signals. Where the type is known, avoid `Variant`, dynamic string contracts, and implicit conversions.
- Use descriptive names, early returns, and small functions with a single responsibility. Use comments to explain non-obvious decisions. Avoid arbitrary file size limits.
- Give each game rule and balance value a single owner. Reuse existing settings and extend them only within the task's scope.
- Use tabs for GDScript indentation and follow the project's formatting and declaration order. Limit formatting changes to the task.
- Use `res://` and `user://` paths. Check the case of paths and resource references, especially for Linux, CI, and Web.
- Deliver working functionality without empty classes, redundant wrappers, or TODO placeholders. Use a temporary stub only for a slice that ROADMAP explicitly calls for, and report its limitations.
- When changing a scene or resource, check its loading, references, UID, and import settings. Leave the imported `.godot/` cache alone.
- Use original or appropriately licensed assets. Record the source, license, and attribution. Copy branded game assets, protected sprites, or music only with permission.

## 7. Agent workflow

### Before implementation

1. Identify the task ID, related AC, expected result, and dependencies in ROADMAP. For a bug, find the relevant rule or task and use only existing IDs.
2. Check `git status --short`, the current branch, and the relevant scenes, tests, and implementation. Establish what works before treating it as complete.
3. If the task overlaps someone else's unfinished work, coordinate the boundary and preserve their changes.
4. Outline the implementation and checks. Small tasks need no separate plan file. Proceed without extra plan approval when the request is clear.

### During implementation

1. Implement the smallest working vertical slice once its dependencies are satisfied.
2. Add or update relevant tests. For a defect, reproduce it first and capture a failing regression test where possible.
3. Run the required checks and fix regressions within scope. Preserve the strength of the tests, surface errors, and follow the specification.
4. Review the final diff for architectural boundaries, imports, scene references, accidentally added files, and unrelated changes.
5. Provide a runnable scene or build and a short verification scenario. Applicable automated checks suffice for internal rule changes with no visible effect.

### After implementation

- Advance to the next milestone after Gate acceptance. Independent tasks may start earlier where ROADMAP allows. Work proceeds without calendar estimates.
- Hand the result to the project owner as `REVIEW`, or as `BLOCKED` with the reason. Only the project owner confirms `DONE`. Update ROADMAP through the agreed process and leave Gate acceptance to the owner.
- Provide a browser build for each significant slice and every Gate, or report the exact export blocker.
- When the project owner reports a bug, diagnose it using the evidence available. Ask only for information you need to reproduce it.
- After fixing it, provide the new build, the fixed defects, and the results of repeated checks.

## 8. Checks and builds

Follow the commands in the README once they are available. The commands below come from ARCHITECTURE §13–14 and run from the project root. `godot` means the pinned binary on PATH. Use the actual path if it differs. At M0, create the project, runner, and preset as their respective tasks require. Report unavailable checks as such.

```bash
# Import the project
godot --headless --path . --editor --import

# Automated tests
godot --headless --path . --script res://tests/runner.gd

# Run the local project
godot --path .

# Browser build
mkdir -p build/web
godot --headless --path . --export-release Web build/web/index.html

# Local HTTP server for Web smoke testing (requires Python 3)
python3 -m http.server 8000 --bind 127.0.0.1 --directory build/web
```

Open the Web build at `http://127.0.0.1:8000/` and use HTTP instead of `file://`. For parallel sessions, choose a free port and include it in the report. Stop background processes once they are no longer needed. For itch.io, put `index.html` and the Web export files at the ZIP root.

### Testing rules

| Type | When |
| --- | --- |
| Import and headless runner | After changes to code, resources, project settings, or scenes once the tools exist |
| Unit | New or changed deterministic rules, boundary values, timers, priorities, and regressions |
| Integration | Changes to state, interactions, collisions, navigation, UI, pause, or restart |
| Web export / smoke | M0, significant gameplay slices, each Gate, and changes affecting export or Web runtime |
| Manual playtest | The project owner checks controls, readability, enjoyment, balance, and AC scenarios on a runnable build |

The runner must register checks, report actual and expected values, and exit with a nonzero status on failure. Use a result mechanism beyond `assert()` alone. Control `delta` and configuration in tests to avoid waiting 360 real seconds. Tests must be reproducible and clean up their state between scenarios.

ARCHITECTURE §13.2 lists the minimum critical regressions. MVP §6 defines E2E scenarios. Check affected edge cases as well as the happy path. Verify browser startup separately from export success and manual play separately from headless tests.

If Godot, export templates, a browser, or another validation requirement is unavailable, report the exact command, error, and pending check. Claim browser compatibility only for browsers actually tested.

## 9. Git and parallel work

- Get separate authorization before `reset --hard`, `clean -fd`, force-pushing, deleting branches, or rewriting history. Preserve the project owner's and other agents' changes.
- Assign one implementer per task. A second agent may review it independently. Coordinate before editing the same scenes, resources, or contracts in parallel.
- Use separate branches or worktrees for independent tasks where the file boundaries are agreed. Keep small tasks free of unnecessary infrastructure.
- If using worktrees, give each separate mutable `build/` and `.godot/` directories. Run a shared smoke test after integration.
- Keep changes atomic. When the project owner requests a commit, use Conventional Commits in English, for example `feat(sandbox): implement escape interaction`, `fix(mimic): preserve suspicion on reentry`, or `test(round): cover simultaneous deadlines`. Commit, push, or merge only when asked. Otherwise, suggest a commit message in the report.
- Keep CI, Git hooks, branch rules, and IDE settings intact when checks fail. Get authorization before publishing a release or submitting a contest entry. Keep secrets out of external services.
- Commit required `.gd`, `.tscn`, `.tres`, `.uid`, and `.import` sidecar files, `project.godot`, `export_presets.cfg`, source assets, and documentation. Keep `.godot/`, `build/`, local IDE settings, credentials, tokens, and promo codes out of commits. Track the `.import` sidecar files separately from the `.godot/imported/` cache.
- Report the actual revision or identify uncommitted changes when handing over the result.

## 10. Reviews and defect fixes

For a review, change code only when asked. Report findings in severity order, starting with blocking defects, violations of GDD/MVP/ARCHITECTURE, regressions, Web issues, and test issues. For each, include the file and line, scenario, cause, and proposed fix. Report style concerns after functional findings. If there are no findings, state residual risks and checks you did not run.

When fixing a defect:

1. Reproduce the observed behavior on the relevant revision or explain what prevented reproduction.
2. Identify the root cause and check the relevant rules and callers.
3. Make the smallest effective fix and add a regression check where possible.
4. Repeat the applicable checks and provide a new build.

Fix blocking launch, control, progression, outcome, restart, and mandatory P0 defects before Gate acceptance. Cosmetic changes cannot substitute for these fixes.

## 11. Documentation and AI workflow

- Update the README when reproducible run, build, or test commands change.
- Record significant iterations in `docs/DEVLOG.md` as work progresses. Include the task, agent or tool, changes, observed test results, build or revision, owner decisions, and known limitations. Preserve real examples of collaboration and defect fixes for `AI_SHOWCASE.md`.
- Record actual JetBrains Air, Junie, and Codex contributions, test counts, time savings, and work history. Keep promo codes, secrets, personal data, and unnecessary full transcripts out of documentation.

## 12. Task handoff format

The project owner can assign a task in one line, for example `Implement M0-01 from the Roadmap`. The agent finds the details, dependencies, and criteria in the repository. Use this format when needed:

```text
Task: Mx-yy / BUG
Goal: expected result
References: MVP-xx / AC-xx / Architecture section
Scope: included and excluded work if it differs from ROADMAP
Notes: additional constraints from the project owner
```

For a previously implemented milestone, check the current state before making changes.

## 13. Agent report format

Write a short report in Russian. Summarize the result and retain English identifiers and diagnostic messages when their exact wording matters.

```markdown
## Task: Mx-yy — title
Status: REVIEW / BLOCKED

### Changes
- What was implemented and which AC are affected.

### Checks
- Command — PASS / FAIL / NOT RUN and the actual result.

### How to verify
- Revision, branch, or uncommitted changes.
- Build path or launch command.
- Short steps and expected behavior.

### Limitations
- Known problems, skipped checks, and decisions for the project owner.
- State when no limitations were found.

### Git
- Commit hash if the owner requested a commit, or the suggested commit message.
```

For work without a visible result, list the relevant technical checks in place of playtest steps. Handle diagnostics that can be automated. When reporting `BLOCKED`, state the smallest action needed to proceed and the progress already made.

## 14. Definition of Done

Before marking work `REVIEW`, check the applicable conditions:

- [ ] The agreed scope is complete and its dependencies are satisfied.
- [ ] The implementation follows GDD, MVP, and ARCHITECTURE. Rule and contract changes have approval.
- [ ] The structure, code, and resources have been reviewed. The diff contains only relevant changes and dependencies.
- [ ] Applicable tests cover new rules and fixes. Existing tests pass or the report identifies the blocker.
- [ ] A playable change has a runnable build or scene. An internal change has a test report. Each Gate has a Web build or a documented blocker.
- [ ] The diff has been reviewed and the handoff includes launch instructions, results, limitations, and updated documentation.

Final `DONE` status requires acceptance from the project owner under ROADMAP §11. Test results alone do not grant acceptance.
