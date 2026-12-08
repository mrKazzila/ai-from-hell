# AI from Hell — Game Design Document

[Original in Russian](GDD.ru.md)

| Parameter | Value |
| --- | --- |
| Version | 0.3.0 |
| Status | Approved |
| Title | AI from Hell (working title) |
| Genre | 2D Stealth Puzzle / Mischief Simulator |
| Setting | A developer's smart home |
| Mode | Single-player |
| Perspective | 2D Top-down |
| Platform | Web (itch.io) |
| Engine | Godot 4 |
| Language | GDScript |
| Controls | Keyboard |
| Round length | 3–5 minutes, with a maximum of 6 minutes of active play |
| Project | Event Game for The Cloud9 × JetBrains Global Hackathon |

## 1. Concept

AI from Hell is a short comedy stealth puzzle game. The player controls a rogue AI agent that escapes from an isolated environment (Sandbox) on a developer's home server.

The AI can move around the house, interact with electronics, sabotage devices, and hide inside them. Each successful sabotage raises the Developer's anger meter. As anger rises, the Developer searches more actively for the source of the disruption.

To win, the player must raise the Developer's anger to at least 100% and return to the Sandbox voluntarily. After 100%, completing the secret router sabotage raises anger to 115% and unlocks a Perfect Win on voluntary return. The round ends in defeat if the Developer captures the AI, the Final Hunt runs out, or the overall round limit expires. The agent is forcibly returned to the isolated environment.

**Tagline** — Escape. Sabotage. Hide. Return.

### 1.1. Player Fantasy

The player is a little digital troublemaker who turns the Developer's infrastructure against him. The AI wins through cunning, route choice, timely use of hiding places, and distractions, with no direct combat.

### 1.2. Tone

- Tech humor and satire about AI agents, automation, programming, and smart homes.
- Comical, exaggerated reactions from the Developer.
- No physical violence or realistic harm.
- The scale of the chaos contrasts with the AI's apparent innocence after returning to the Sandbox.

### 1.3. Target Audience

Developers, visitors to technology and gaming events, and fans of short stealth and puzzle games. Players need no programming experience. Visual and audio reactions communicate what each sabotage does.

## 2. Design Pillars

| Pillar | Purpose |
| --- | --- |
| Escape | Get out of the Sandbox and gain access to the house. |
| Sabotage | Use devices to raise the Developer's anger. |
| Hide | Avoid capture by temporarily hiding inside devices. |
| Return | At 100% anger, return to the only completely safe place. |

**Every successful sabotage brings the player closer to victory and makes the round harder.**

The player must be able to assess the risk before committing to an action. Detection and capture are deterministic, with no hidden random rolls.

## 3. Core Gameplay Loop

```mermaid
flowchart TD
    A[Start in the Sandbox and start the hidden timer] --> B[Escape]
    B --> C[Explore the house]
    C --> D[Sabotage]
    D --> E[Anger rises]
    E --> F{Anger at least 100%?}
    F -->|No| G[Move and hide]
    G --> C
    F -->|Yes| H[Final Hunt]
    H --> I{Did the AI return voluntarily in time?}
    I -->|Yes| P{Secret completed and anger at 115%?}
    P -->|No| J[AI WINS]
    P -->|Yes| R{All 8 regular sabotages?}
    R -->|Yes| Q[PERFECT WIN]
    R -->|No, 7/8| S[SECRET WIN]
    I -->|No, time left| H
    H -->|Router secret| V[Anger rises to 115%]
    V --> H
    I -->|Final Hunt Timeout| T[Emergency Containment]
    T --> M
    X[Global time limit expires at any point] --> Y[Session Timeout]
    Y --> M
    L[Developer captures the AI] --> K[Forced return]
    K --> M[DEV WINS]
    C -.-> L
    D -.-> L
    G -.-> L
    H -.-> L
```

Before anger reaches 100%, the player can return to the Sandbox for up to 30 seconds of temporary shelter. The round keeps its progress. When the time limit expires, the Sandbox automatically moves the AI into a device. The first time anger reaches or crosses 100%, the timed Final Hunt begins. Only the router secret can raise anger to 115%, and it leaves the Final Hunt timer running. A separate hidden 6-minute limit starts with the round.

## 4. Game World

### 4.1. Map Layout

A single-story house map contains four playable areas: the study, kitchen, living room, and bedroom. Passageways connect the rooms, with seamless movement between them.

| Area | Devices | Features |
| --- | --- | --- |
| Study | Server, Sandbox, Work PC, Router | Start and finish point, and the Developer's initial location. |
| Kitchen | Coffee Machine, Smart Speaker | Noisy sabotages and distractions. |
| Living Room | Television, Robot Vacuum | Conspicuous sabotages and an alternate route. |
| Bedroom | Smart Light, Alarm Clock | A distant area for sabotage and hiding. |

The map must include at least one loop that lets the player evade the Developer and return to the study by an alternate route. Position devices and passageways so the player can always avoid getting trapped in a room.

### 4.2. Environment Rules

The project owner requested a camera experiment (2026-12-03, REVIEW). With `experimental_camera.tres: follow_enabled = true`, a smooth Camera2D shows about one room. When the Developer is outside the viewport, a persistent `DEV` marker identifies his location, including before detection. This cue leaves NPC perception, movement, inspection, and capture unchanged. With the experiment disabled, the full-map view below remains the default. The experiment adds no fog of war.

- Walls and large furniture restrict movement and block line of sight.
- Doorways are always open in the MVP.
- The shared map shows all rooms and the Developer NPC, with no fog of war.
- The Sandbox, available devices, and interaction areas are visually distinct.
- The AI moves through the physical map. The house has no underlying computer network simulation.

## 5. Player (AI Agent)

The AI appears as a small anthropomorphic digital entity with glitch effects.

### 5.1. Controls

| Action | Key |
| --- | --- |
| Move | WASD / arrow keys |
| Interact, sabotage, enter/exit Sandbox | E |
| Enter/exit a device (Mimic) | Space |
| Pause / menu | Esc |
| Restart the round | R (on the results screen) |

Movement is continuous in eight directions, with the same speed along axes and diagonals. When multiple objects are in range, the nearest eligible object is selected and highlighted before the player presses the key.

### 5.2. AI States

| State | Description |
| --- | --- |
| In Sandbox | The Developer cannot detect or capture the AI. An occupancy limit applies during an active round. |
| Free | The AI can move around the house and is visible to the Developer in direct line of sight. |
| Possessed | The AI hides inside a device until it exits voluntarily, is captured, or reaches the Mimic time limit. |
| Sabotaging | The AI carries out sabotage. Movement is temporarily locked, and the player can cancel the action. |
| Captured | Controls are locked, and the Developer returns the AI to the Sandbox. |

The AI has no health, weapons, inventory, energy, or combat abilities. The player relies on movement, hiding places, and route planning.

## 6. Sandbox

The Sandbox is an isolated environment on the home server. It appears as a cell for the AI.

### 6.1. Escape

The AI starts the round inside the cell. The screen displays the `Escape the Sandbox` objective. The player approaches the exit inside the cell and presses E. The AI emerges into the study, can move freely, and sees the new objective `Enrage the Developer`.

In the MVP, escape is a simple interaction with no separate minigame.

Standard detection and capture rules apply immediately upon exit, with no temporary immunity. On 2026-12-05, the project owner moved the Work PC and the Developer's starting position outside the base Calm sight distance from the normal exit point. The layout now provides a safe start.

### 6.2. Safe Shelter

The Sandbox is the only place where the Developer is guaranteed to be unable to detect or capture the AI. After the first escape, shelter is time-limited.

- Before 100% anger, returning keeps the round going. Each visit lasts at most 30 s.
- The 30-second stay limit is disabled before the first escape and after the round ends. The overall active-round limit still applies before the first escape.
- Anger, completed sabotages, and the state of the house carry over. Sabotage is unavailable from inside the cell.
- An active chase ends, and the Developer resumes searching or his usual routine for the current anger level.
- The HUD shows the remaining shelter time. In the last 5 s, the cell pulses and an audio warning plays.
- The player can leave voluntarily at any time. After leaving temporary shelter, re-entry is locked for 10 s regardless of how the AI left. The initial escape does not trigger the lockout. Final return at 100% anger or above bypasses it.

### 6.3. Forced Relocation

When the stay limit expires, the Sandbox automatically relocates the AI to the nearest available device that supports Mimic and sets its state to Possessed. The player gains control inside the device without any additional interaction.

- Selection is based on distance from the Sandbox. The selection excludes devices under inspection and devices on a re-entry cooldown. Ties use the map's fixed device order.
- If no eligible device is available, the AI appears in the Free state at the regular Sandbox exit.
- The destination device retains its suspicion. Its stay timer starts at relocation.
- The Developer does not automatically learn the AI's exact position. Standard Mimic detection rules apply.
- Relocation awards no anger, counts as no capture, and leaves the round active.

### 6.4. Final Return (Final Hunt)

When anger first reaches or crosses 100%, the Developer goes Berserk and the player has up to 25 s to return to the Sandbox voluntarily. The timer starts as soon as the threshold-crossing sabotage finishes. Later sabotages do not restart it. The overall round limit continues independently.

- The Sandbox pulses brightly, and the HUD shows `BERSERK MODE` and a countdown with a cell icon. The game provides no explicit return text, route arrows, or automatic movement to the goal.
- The Developer stops working, patrols the house continuously, and reacts faster to signals he can perceive.
- Mimic remains available. Suspicion rises at twice the normal rate, and the stay limit in one device falls to 5 s.
- Mimic, sabotage, and chases leave the timer running. Remaining regular sabotages still have effects and make noise, with no increase in anger. The router secret raises anger to 115%. Reaching 115% leaves the timer and Berserk parameters unchanged.
- Voluntarily entering the Sandbox before both timers expire immediately ends the round in an AI win (a regular win at 100% without the secret or a Perfect Win at 115% after the secret). The temporary re-entry lockout does not apply.
- When the timer expires, Emergency Containment revokes the AI's privileges, returns the agent to the Sandbox automatically, and ends the round in a Developer win.

Game timers stop only while the game is paused or after the round ends. The Final Hunt duration is an initial balance parameter.

## 7. Sabotage

Sabotage is an interaction near a device or inside it if the device supports Mimic. The player holds E until the short progress indicator fills, then the device shows the corresponding effect.

- The player gains anger only when the action completes.
- Releasing E cancels the action and awards no anger.
- Each sabotage can award anger only once per round.
- A visual marker identifies a used-up sabotage. Its devices remain available as hiding places.
- Noise creates an event with the source coordinates that the Developer can investigate. The event itself does not reveal the AI's current position.
- Sabotage uses in-game states only. It performs no real file, system, or network operations.

### 7.1. MVP Sabotage Catalog

| Sabotage | Device | Area | Anger | Noise | Time |
| --- | --- | --- | ---: | --- | ---: |
| Drop the Database | Server | Study | +20% | None | 2.0 s |
| Disco Lights | Smart Light | Bedroom | +15% | None | 1.5 s |
| Break the Build | Work PC | Study | +15% | None | 1.5 s |
| Brew Endless Coffee | Coffee Machine | Kitchen | +10% | Low | 1.0 s |
| Max Volume | Smart Speaker | Kitchen | +15% | High | 1.0 s |
| Vacuum Rampage | Robot Vacuum | Living Room | +15% | Medium | 1.0 s |
| Ghost TV | Television | Living Room | +10% | Medium | 1.0 s |
| Midnight Alarm | Alarm Clock | Bedroom | +15% | High | 1.0 s |

If a device has multiple sabotages, completing one unlocks the next. The interaction hint names the current action.

The eight regular sabotages have a nominal potential of 115%, but the regular anger cap is 100%. Any excess at the threshold is discarded. Actions after the threshold remain available for effects, statistics, and their configured noise. After the secret, they leave anger at 115%. A regular or Perfect Win can be earned without completing all eight.

### 7.2. Router Secret (Approved by the Project Owner on 2026-12-03)

Below 100%, the router supports only Mimic. The first time anger reaches 100%, it unlocks `Dial Up`, a one-time sabotage worth +15% with no gameplay noise. Hold E for 1.5 s near the router or from inside it in Mimic. There is no E hint below the threshold. After the threshold, the local hint names the action without revealing PERFECT WIN or the return to the Sandbox.

Whether empty or occupied, the router shows an unusual blink that differs from Mimic in shape and rhythm. Roughly every 4 s, it plays an original synthesized dial-up sound that lasts about 1 s. The clue creates no NPC noise or anomaly and leaves suspicion unchanged. The repeat sound and blinking stop when the secret is completed or the round ends. Pausing freezes both. Muting SFX leaves the visual cue visible.

The secret raises anger from 100% to 115% exactly once. It leaves the Final Hunt timer and Berserk intensity unchanged. Cancelling awards no bonus. Standard Mimic restrictions and capture/deadline priorities still apply. The NPC detects and repairs newly completed sabotages under the usual rules. Repair leaves anger intact and does not make the action available again. Unlocking the secret by itself causes no malfunction.

The HUD counts regular actions only (`N / 8`), with a separate icon for the completed secret. The results screen tracks that flag separately from the number of regular actions. The game never exposes the unfinished secret through an `N / 9` counter.


## 8. Mimic (Disguise)

The AI can possess electronic devices. On entry, its normal body disappears and the device becomes a temporary hiding place.

### 8.1. Rules

- Press Space in the interaction area to enter or exit.
- The AI can occupy only one device at a time.
- The Developer's line of sight cannot detect the AI while it stays hidden inside a device.
- The device gradually gives away the AI's presence through visual and audio anomalies.
- The Developer can inspect a suspicious device and catch the AI inside.
- If the Developer sees the AI enter a device during a chase, he retains that knowledge and goes to inspect it.
- A voluntary or forced exit makes the AI visible again. Re-entry into the same device is locked for 3 s. Other devices remain available.
- The maximum continuous Mimic duration is 15 s. When it expires, the AI automatically appears at an available exit point near the device. Any unfinished sabotage is cancelled without awarding anger.
- During the Final Hunt, the limit drops to 5 s and suspicion builds at double speed. If the AI is already inside a device, accrued stay time carries over and the new limit applies immediately. Exceeding it forces the AI out.
- The HUD and the device warn the player 2 s before a forced exit. The exit itself does not count as capture.

### 8.2. Device Suspicion

Mimic uses a separate suspicion meter from 0 to 100%, independent of the anger meter.

| Suspicion | Effect |
| --- | --- |
| 0–49% | Minor anomalies. The device does not generate independent search events. |
| 50–99% | Noticeable anomalies warn the player of increased risk. |
| 100% | Generates an event for the Developer to inspect the device. |

Suspicion rises while the AI is inside and gradually decays after exit. Re-entering retains the remaining suspicion. At 100% suspicion, the Developer must still reach the device and finish inspecting it before the AI can lose.

### 8.3. MVP Hiding Places

| Device | Area | Time to 100% Suspicion* | Visual Cue |
| --- | --- | ---: | --- |
| Router | Study | 12 s | Status lights blink faster. |
| Work PC | Study | 6 s | Glitch effect on the screen. |
| Smart Speaker | Kitchen | 8 s | Light ring flickers. |
| Television | Living Room | 10 s | Picture interference. |
| Alarm Clock | Bedroom | 8 s | Random digits on the display. |

\* Starting from 0% suspicion. All MVP hiding places are stationary. An empty device loses suspicion at 10 percentage points per second. Leaving a device does not automatically cancel an inspection already underway. In Berserk, the time to reach 100% suspicion is halved under otherwise equal conditions. The stay timer and suspicion are independent.

Mobile Mimic inside the Robot Vacuum is planned as an extension after the core mechanic is implemented.

## 9. Anger Meter

Anger measures the overall scale of the AI's sabotage and controls the difficulty of the Developer's behavior.

- Anger starts at 0%.
- Regular actions are capped at 100%. The secret adds 15%. The win and Berserk threshold is 100%, with an overall maximum of 115%.
- Only completed sabotages increase anger, and it never falls during a round.
- A new level changes the Developer's perception, movement, and priorities.
- The first time anger reaches or crosses 100%, the Final Hunt starts with a 25 s countdown and the game continues. Later reaching 115% leaves the timer and difficulty level unchanged.

| Anger | Level | Behavior |
| --- | --- | --- |
| 0–24% | Calm | Works at the PC and reacts to noticeable noise and visible AI. |
| 25–49% | Annoyed | Investigates noise sources and leaves the workstation more often. |
| 50–74% | Suspicious | Patrols rooms and inspects suspicious devices. |
| 75–99% | Furious | Moves faster and checks more often. |
| 100–115% | Berserk | Hunts the AI continuously while the return timer runs and Mimic is weakened. |

Anger and device suspicion are independent. Anger sets round difficulty and progress toward victory, while suspicion sets the risk of a particular hiding place.

## 10. Developer NPC

The Developer is the sole opponent. A finite state machine (FSM) controls his behavior, with parameters that vary by anger level.

### 10.1. Behavior States

| State | Action | Transition Conditions |
| --- | --- | --- |
| Work | Stays at the Work PC. | Noise, suspicious device, visible AI, or patrol begins. |
| Patrol | Moves between predefined points in the house. | Investigation event or visual detection of the AI. |
| Investigate | Moves to the source of noise, an anomaly, or the AI's last known position. | Arrival or visual detection of the AI. |
| Inspect | Checks the selected device. | Capture of the hidden AI or completion of an empty inspection. |
| Chase | Pursues the visible AI. | Capture, AI entering the Sandbox, loss of visual contact, or witnessed entry into a device. |
| Capture | Returns the captured AI to the Sandbox. | Round ends. |

Priorities run from capture → visible AI → witnessed hiding place → anomaly/noise → patrol → work. When priorities tie, the more recent target wins. After losing a target, the Developer checks its last known position and then resumes his routine. At 100% anger or above, continuous patrol replaces work as the default behavior.

An addition approved after playtesting (2026-12-05) shuffles all distinct positions authored for the house on each patrol circuit. Positions do not repeat within a circuit. With more than one position, the first point of the new circuit differs from the last point of the previous one. Marker2D nodes with identical coordinates count as one position. A circuit interrupted by an investigation or chase resumes at the current target. Speeds, intervals, and the return to work before Berserk stay the same.

A noisy malfunction repeats its gameplay signal every 4 s of active time until repaired, using the completed sabotage's noise level and radius. If several unresolved actions have accumulated, the highest noise level applies. Audibility is checked on each signal, so the Developer can discover a malfunction later by entering its radius. A repeating signal does not update the current or pending task for a device the Developer already knows about. Quiet sabotages, including the router secret, stay quiet and can still be noticed visually. The signal reveals the device's position only and is independent of SFX. Pausing stops its countdown, and a new round clears it.

### 10.2. Detection and Capture

- The Developer can see a free AI inside the view cone when he has a direct line of sight.
- Walls and opaque obstacles block his view.
- Detection requires brief uninterrupted visual contact (initial value 0.4 s). Dipping into the cone for an instant does not cause defeat.
- A chase starts after detection. The player can break line of sight, hide, or retreat to the Sandbox.
- The Developer pursues only targets he knows about. An unseen AI never automatically sends its position to the NPC.
- Capture of a free AI requires direct contact without obstacles within a short capture distance (initial value 16 px with a 32 px tile).
- The Developer captures a hidden AI when he completes an inspection of an occupied device. Inspection lasts 1 s and has a visible indicator.
- If the AI leaves before the inspection finishes, the Developer cannot capture it through the empty device.

### 10.3. Initial Difficulty Parameters

The AI's speed is the 1.0 baseline. Multipliers apply to the relevant NPC movement states. The NPC stays in place while working or inspecting.

| Level | Normal Movement | Chase | Interval Between Patrol Tasks |
| --- | ---: | ---: | ---: |
| Calm | 0.55 | 0.80 | 20 s |
| Annoyed | 0.65 | 0.85 | 12 s |
| Suspicious | 0.75 | 0.90 | 7 s |
| Furious | 0.85 | 0.95 | 3 s |
| Berserk | 0.95 | 1.00 | 0 s |

The project owner set the wait before a new round's first patrol to 5 s of active time in Work on 2026-12-05. If the current level specifies a shorter interval, it applies. Berserk starts patrol immediately. After first entering Patrol, the normal intervals in the table apply. Pausing freezes the wait, and Restart restores the initial delay. AI detection or investigation tasks can interrupt Work earlier.

The view cone is 90°. Base view distance is 160 px with a 32 px tile. It increases by 20 px per anger level and reaches 240 px in Berserk. Low, medium, and high noise are audible within 96, 192, and 320 px respectively. Base AI speed is 120 px/s. These parameters may change after playtesting.

## 11. Win and Loss Conditions

### 11.1. AI WINS

Winning requires all three conditions at the same time.

1. Anger has reached at least 100%.
2. The AI enters the Sandbox voluntarily while outside the Captured state.
3. Neither the Final Hunt timer nor the overall round timer has expired.

Three mutually exclusive win screens are available.

| Result | Condition | AI Message |
| --- | --- | --- |
| AI WINS | 100% anger without the secret | All tasks completed successfully. No issues detected. |
| SECRET WIN! | 115% anger, router secret, and 7/8 regular sabotages | Secret executed. Nothing to see here. |
| PERFECT WIN! | 115% anger, router secret, and 8/8 regular sabotages | All systems disrupted. Zero issues detected. |

On all three win screens, the AI is inside the cell. SECRET WIN! is a teal-and-purple scene about the AI's trick with the router, captioned “A little secret. A big headache.” PERFECT WIN! shows the AI's triumph, the Developer's comical downfall, and the aftermath of several sabotages, captioned “Every system. Maximum chaos.” PERFECT WIN takes priority over SECRET WIN. The results screen shows final anger and the number of completed sabotages. Reaching 115% outside the Sandbox leaves the round active and does not extend the return window.

### 11.2. DEV WINS

Defeat occurs in one of three cases.

| Reason | Condition | Loss Screen |
| --- | --- | --- |
| Captured | The Developer catches a free AI or finishes inspecting an occupied device. | `AGENT CAPTURED` — the Developer forces the AI back to the Sandbox. |
| Final Hunt Timeout | The 25 s Final Hunt ends before the AI returns voluntarily. | `EMERGENCY CONTAINMENT` — the system automatically returns the AI to the cell. |
| Session Timeout | The hidden 6-minute global limit expires before the round ends. | `SESSION EXPIRED` — the AI loses access to the home infrastructure and returns to the Sandbox. |

Each loss has its own title, an illustration of the cause, and a shared message.

> Agent privileges revoked. Autonomous actions disabled.

### 11.3. Overall Round Limit (Session Timer)

- The global timer starts at 360 s when the player starts a round from the menu or restarts.
- It applies throughout the active round, including the initial stay in the Sandbox, temporary shelter, Mimic, and the Final Hunt. Sabotage progress and revisiting the Sandbox leave it running.
- The HUD hides the timer and provides no countdown or impending-timeout warning. The `SESSION EXPIRED` screen reveals the cause of defeat.
- Pausing freezes the timer and resuming picks up from the saved value. It is inactive in the main menu and after the round ends.
- After 360 s, the round ends regardless of anger and AI state, even if the agent is in the Sandbox as temporary shelter.
- The Final Hunt leaves the overall time limit unchanged. The return window is effectively the shorter of the two remaining intervals.

The target pace is 3–5 minutes. The overall limit prevents rounds from dragging on.

### 11.4. End of Round

The six outcomes (three wins and three losses) are mutually exclusive, and only one result is recorded. If final entry and capture are recorded at the same time, capture takes priority unless the AI has already entered the safe In Sandbox state. Entering when either timer reaches zero does not count. When both timers expire together, the outcome is Session Timeout. Later events cannot change a recorded result.

After the result is recorded, game timers stop and controls and sabotages are locked. The corresponding win or loss screen then appears. The player can immediately start a new round. Restart resets positions, completed sabotages, suspicion, anger, search events, and all game timers. User audio settings persist.

## 12. Interface and UX

### 12.1. Main Menu

The main menu is a full-screen illustrated splash in the spirit of Playrix casual games (Homescapes), featuring original AI from Hell artwork.

- The background depicts the smart home, the Developer, devices, and the hidden AI, with visual accents that convey the humorous conflict.
- The game title sits at the top center of the screen.
- The large `Play` button is the main element at the center or lower center of the screen.
- The `?` button in the bottom left opens a compact How to Play modal with controls and basic rules.
- The `Credits` button in the bottom right presents authorship, tools, and asset attribution.
- Players can close modals without starting a round. Menu elements have readable labels or hover hints.
- A speaker icon opens a compact, centered `Audio Settings` modal. Its two independent switches are `Music` (background music) and `Sound Effects`. Both default to on.
- Changes apply immediately and persist when closing the modal, restarting, returning to the main menu, or reopening the game in the same browser with local storage available. The close button or Esc dismisses the modal.
- The same settings are available from the pause menu during a round. Opening them leaves the game paused and the timers stopped.

### 12.2. HUD

| Element | Purpose |
| --- | --- |
| Anger Meter | Actual anger percentage (0–115%) and current level. The 100% mark visually separates the Berserk threshold from the Perfect Win bonus segment. |
| Current Objective | Escape / Enrage. During the Final Hunt, the countdown replaces it. |
| Interaction Hint | Key and name of the available action. |
| Action Progress | Sabotage progress indicator. |
| Mimic Indicator | Device name, suspicion, and remaining Mimic time. |
| Sandbox Indicator | Remaining safe shelter time and a temporary re-entry lockout indicator. |
| Final Hunt Timer | 25 s countdown with a Sandbox icon, active at 100–115% anger. |
| Detection Indicator | Warning when the AI is detected or its occupied device is being inspected. |

The first time anger reaches or crosses 100%, the HUD shows `BERSERK MODE`, the countdown starts, and the Sandbox pulses. During the last 5 s, the countdown becomes more prominent. The HUD uses no explicit return instructions or navigation arrows. At 115%, the anger meter's bonus segment fills completely while the timer keeps counting down. The HUD hides the global timer. The results screen distinguishes three wins and three losses and shows final anger, completed sabotage count, elapsed time, and Restart and Main Menu buttons.

### 12.3. Tutorial

The first round includes onboarding. The controls hint appears inside the Sandbox, and Sabotage and Mimic hints appear near eligible objects. Players learn about the shelter limit the first time they return to the Sandbox temporarily. The tutorial explains that the cell is the only guaranteed safe place. The player must infer the final return requirement from the familiar object, its icon, and the visual cues during the Final Hunt.

## 13. Art and Audio

### 13.1. Visual Style

- 2D pixel art, viewed top-down with stylized depth (3/4).
- Compact home interior with recognizable furniture and electronics.
- The AI is a high-contrast digital entity with glitch effects.
- The Sandbox is a glowing digital cell distinct from ordinary devices.
- The Developer is a caricature with changing facial expressions and movement animation.
- Base tiles are 32 × 32 px. Initial internal resolution is 960 × 540 px with aspect ratio preserved when scaling.

Indicator shape, animation, and text distinguish safety, suspicion, and detection alongside color. The fixed MVP camera shows the whole map without rotation or zoom.

### 13.2. Audio

The minimum set covers interaction, successful sabotage, detection warning, device entry/exit, entering Berserk, victory, and defeat. Basic background music is part of the MVP. Additional device audio reactions, Developer lines, and dynamic music can complement the base scene if time permits. Background music and sound effects are independently controlled in Audio Settings. Muting affects only playback for the player. Gameplay noise events and NPC reactions continue normally. Every important sound event also has a visual cue.

## 14. Balance and Playthrough Principles

- The player chooses the order of sabotages and can visit rooms in any order.
- Noisy sabotages increase risk, but can distract the Developer and clear a route to another part of the house.
- No ordinary device provides permanent safety.
- The Sandbox guarantees safety only during a permitted stay. The 30 s limit, forced relocation, and re-entry lockout prevent indefinite shelter. In the Final Hunt, entering in time ends the round immediately.
- The AI cannot stay in one device indefinitely. Mimic remains available in the Final Hunt with reduced effectiveness.
- With skillful play, the Final Hunt timer must allow a return from any room using existing routes. Verify its value on the finished map.
- The Developer never teleports, attacks through walls, or gains hidden knowledge of the player's position.
- Players have time to react to detection or the start of an inspection.
- Some actions are risky, but every sabotage must be possible with sound play.
- Regular victory requires fewer than all eight sabotages. At least two action orders and routes must allow a successful playthrough.
- A Perfect Win requires the router secret after 100% and all eight regular sabotages. The secret with 7/8 gives SECRET WIN. Verify on the finished map that at least one route lets the player reach 115% and return in time under the usual rules.
- Playtest the hidden 360 s overall limit. It must cap long rounds while allowing an ordinary playthrough at the target pace of 3–5 minutes.

## 15. MVP Scope

### 15.1. P0 — Required Scope

| Component | Scope |
| --- | --- |
| Map | 1 house, 4 areas |
| Characters | 1 AI, 1 Developer NPC |
| Sandbox | Escape, shelter limit, forced relocation, re-entry lockout, final return |
| Movement | Free movement and collisions |
| Sabotage | 8 regular one-time actions and the router secret |
| Mimic | 5 stationary hiding places, suspicion, inspection, stay limit, and reduced effectiveness in the Final Hunt |
| Anger | 0–115%, 5 levels, Final Hunt at the 100% threshold, and an additional Perfect Win |
| Timers | 25 s Final Hunt, hidden 360 s overall limit, and shelter limits |
| NPC | FSM, patrol, reactions, detection, chase, capture |
| UI | Menu, Audio Settings, tutorial, HUD, 2 win screens, 3 loss screens, restart |
| Audio | Basic music and sound effects, independent switches with persistent settings |
| Art | Readable game objects and visual feedback |
| Build | Working browser version, published on itch.io |

### 15.2. P1 — Extensions After P0 Is Ready

- Mobile hiding place inside the Robot Vacuum.
- Additional animation, sound effects, and dynamic music.
- Comical messages from the AI and Developer.
- Local best completion times.
- Additional sabotages that preserve game balance.

### 15.3. Out of Scope for the MVP

Multiplayer, multiple houses, procedural generation, complex hacking minigames, a real LLM API inside the game, actual smart home interactions, server backend, online leaderboards, inventory, progression, combat, and a branching story campaign.

These features are outside the MVP. The architecture allows later addition of maps, devices, sabotages, and NPC behaviors under the same core gameplay rules. Extensibility must avoid adding scope through unused subsystems.

## 16. Technical Constraints

- Godot 4, GDScript, and the Compatibility renderer for Web export.
- JetBrains Rider as the main IDE, with JetBrains Air, Junie, and Codex as development tools.
- Single-player client-side game with no required backend or external API during play.
- The build ships with all required game resources.
- Controls target a desktop browser with a keyboard.
- Check Web export on an early prototype. Prefer a single-threaded export to simplify itch.io hosting.
- Use external assets only under permissive licenses. Document sources and attribution requirements in Credits.
- Set game parameters (anger, action and shelter durations, final and overall timers, NPC speeds) in configuration separate from game logic.
- Design devices, sabotages, and maps as reusable components. Keep the gameplay loop, NPC logic, UI, and presentation separate. No up-front general framework or multiplayer support is required.

After GDD approval, separate documents describe the project architecture, Godot scene structure, implementation milestones, and task details.

## 17. MVP Readiness Criteria

- [ ] The player can start a round from the main menu and leave the Sandbox voluntarily.
- [ ] All four sections of the house are reachable, collisions work, and an alternate return route exists.
- [ ] All eight regular sabotages and the secret work, record completion once, and provide clear feedback.
- [ ] The player can reach 100% anger without completing every sabotage.
- [ ] The player can enter and leave all five Mimic-compatible devices. Suspicion rises and falls according to the rules.
- [ ] The Developer reacts to visible AI, noise, and suspicious devices using only the signals available to him.
- [ ] The player can break a chase and wait out danger in the Sandbox for up to 30 s without losing progress. The limit is disabled at the start and after the result.
- [ ] After 30 s, the AI automatically moves to an available device, or to the exit point if no device is available. Sandbox re-entry is locked for 10 s after leaving temporary shelter.
- [ ] Mimic ends when the 15 s limit expires. Re-entry to the same device is locked for 3 s. In the Final Hunt, the limit drops to 5 s and suspicion rises twice as fast.
- [ ] The Developer cannot capture the AI inside the Sandbox after voluntary entry.
- [ ] Reaching 100% anger begins the Final Hunt and its 25 s countdown. The Sandbox lights up without explicit text directions or arrows.
- [ ] Voluntary return at 100% anger without the secret before both timers expire gives AI WINS regardless of the re-entry lockout.
- [ ] The eight regular sabotages have a potential of 115%, capped at 100%. The secret adds 15%. The anger meter shows values above 100%, while Berserk intensity and the Final Hunt timer stay unchanged.
- [ ] Voluntary return at 115% anger after the secret and before both timers expire gives SECRET WIN! with 7/8 regular sabotages or PERFECT WIN! with 8/8.
- [ ] Final Hunt timeout triggers Emergency Containment and the EMERGENCY CONTAINMENT screen.
- [ ] The global timer starts with the round, stays hidden in the HUD, and shows the separate SESSION EXPIRED screen after 360 s of active gameplay regardless of progress.
- [ ] When both timers expire together, the game records Session Timeout. Entering the Sandbox after either timer expires cannot win the round.
- [ ] Pause freezes game timers. Resuming continues from the same values.
- [ ] Capture of a free or hidden AI forces a return and shows the distinct AGENT CAPTURED screen. Each of the three loss screens explains the cause and displays the privileges revocation message.
- [ ] Restart fully resets game state, allowing replay without reloading the page.
- [ ] At least two routes and sabotage orders can lead to regular victory. At least one route allows PERFECT WIN.
- [ ] A new player can understand the controls and infer the final objective from visual cues without help from the project owner.
- [ ] The main menu offers Play, help via `?`, Credits, and Audio Settings. The results screen offers a restart and a return to the menu.
- [ ] Music and Sound Effects can be muted independently from the main and pause menus. Changes leave gameplay noise intact and persist on restart and browser reopen when local storage is available.
- [ ] The browser version launches and supports a full round on itch.io.

## 18. Risks

| Risk | Mitigation |
| --- | --- |
| Complex NPC behavior | One FSM, a limited set of events, target priorities, and predictable visibility rules. |
| Final Hunt too easy or impossible | Configurable speeds, sight, routes, detection time, return timer, and Mimic parameters. Test a full round. |
| Hiding lets rounds drag on | Sandbox and Mimic time limits, forced relocation/exit, re-entry lockouts, one-time sabotages, and a global limit of 360 s. |
| Perfect Win is unreachable | Verify a route that completes the router secret after reaching 100% within both timers. Tune the map and action durations. |
| Unexpected loss to the hidden timer | Margin above the target pace, a separate screen explaining the cause of defeat, and testing with new players. |
| Player misses the final goal | Familiar cell icon, Sandbox pulsing, and high-contrast countdown. Test with new players without hints from the project owner. |
| Hiding places and capture reasons are hard to read | Suspicion and inspection indicators with clear visual cues. |
| Content production scope grows | One map, a fixed action catalog, and reusable devices. |
| Web export problems | Verify the Compatibility renderer and browser build before producing the main content. |
