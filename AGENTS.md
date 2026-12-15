# Agent instructions — AI From Hell

Shared guidance for Codex, Junie and JetBrains Air. Read README.md, the assigned
issue or task, and relevant sections of docs/GDD.md, docs/MVP.md and
docs/ARCHITECTURE.md before editing. These public documents are sufficient for
ongoing development; a private maintainer archive is not a prerequisite.

## Scope and ownership

- Implement only the assigned task. Get the owner's decision before changing
  approved mechanics, balance, acceptance criteria, public contracts, architecture
  boundaries, dependencies or publishing anything.
- Check branch, worktrees and `git status --short` first. Preserve existing edits.
  Do not modify experimental branches unless explicitly assigned.
- Do not commit, push, merge, rewrite history or discard work without authorization.
- Use GitHub Issues (and Projects when available) for future planning. Do not
  recreate a public milestone diary. Keep historical reports in the ignored local
  `.maintainer/` directory, when present; never make tooling depend on that archive.
- Report completed work as REVIEW; only the owner confirms DONE and playtest acceptance.

## Sources of truth

- GDD: approved game rules, balance and UX.
- MVP: requirement/acceptance IDs and end-to-end scenarios, not a completion report.
- ARCHITECTURE: component contracts, ownership and ordered game-step processing.
- README and DEVELOPMENT: pinned engine and reproducible engineering commands.

Identify conflicting specifications rather than silently changing rules. Preserve
approved criteria when reorganizing documentation. Keep test configurations out
of release defaults. Existing identifiers remain valid for regression reports.

## Implementation constraints

- Standard Godot without .NET, typed GDScript, native scenes/resources/signals,
  Compatibility renderer and single-threaded Web. Use the README's pinned version.
- Keep scenes beside scripts in `game/`, assets in `assets/`, tests in `tests/`.
- App owns lifecycle/settings; each round has fresh state. RoundController (in
  `game/round/round.gd`) coordinates the step; RoundRules owns outcomes;
  RoundClock owns round deadlines. UI displays state and sends player intent.
- Use explicit dependencies, typed direct commands and notification signals.
  No global EventBus, Autoload, ECS, DI container or general FSM framework.
- Shared Resources are immutable during play; mutable state belongs to the round.
- NPC decisions use observable signals. No hidden player knowledge, teleporting
  NPCs or captures through walls. Audio settings must not affect perceived noise.
- Preserve the game-step priorities in ARCHITECTURE §11.3, including SECRET_WIN.
  One step sets at most one outcome; pause freezes counters, restart resets them.
- Do not alter timers, anger caps, secret conditions, Mimic, Sandbox rules or the
  hidden Session Timer without approval. Use GDD values and their existing owners.
- Use tabs in GDScript, typed fields/parameters/returns/signals, snake_case names,
  PascalCase classes/nodes and UPPER_SNAKE_CASE constants. Keep changes focused.
- Use English for code, comments, in-game text and canonical documentation.
  Reports to the owner are in Russian.
- Keep `.uid` and `.import` sidecars. Do not edit the `.godot/` cache manually.
  Check path case, `res://` references, resource imports and callers of contracts.
- Preserve attribution and original asset sources. No copied third-party assets
  without suitable licensing; do not install plugins or runtime services unasked.

## Verification and handoff

Follow the task's requested verification scope and the commands in README and
DEVELOPMENT. Use controlled delta for deterministic rules and timer boundaries.
For defect fixes, reproduce the issue and add a focused regression where possible.
Do not weaken tests or fix unrelated failures. Separate automated checks, browser
startup and owner playtesting; never claim an unavailable check passed.

Review the diff for unrelated files, secrets, imports, references and export
contents. Report changed files, branch/revision, actual checks, runnable build or
exact blocker, and remaining limitations. Keep historical QA evidence locally.
