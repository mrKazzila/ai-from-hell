# AI from Hell — Game Design Document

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
- Each successful regular sabotage starts a global cooldown based on the completed device. It blocks other regular sabotages, including during Final Hunt. Movement, Mimic, Sandbox and the Router Secret remain available. Pause freezes the cooldown. Restart and round completion clear it. A fresh E press is required after expiry. Longer locks show fractional seconds and a small progress bar near eligible regular targets. Short locks show feedback on a blocked attempt.
- Cooldowns in seconds: Smart Light 0.2, Alarm Clock 0.4, Smart Speaker 0.6, Television 1.0, Coffee Machine 1.2, Robot Vacuum 1.7, Work PC 2.2, Server 3.2 and Router Secret 0.0.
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

Completing `Dial Up` turns off decorative lamps, garlands, and their ambient glows for the rest of the round. The house becomes darker while the Sandbox retains its full glow. Unlocking or cancelling the action, Mimic interactions, other sabotages, and NPC repairs do not change this lighting state. A fresh round restores normal lighting. This is presentation only and does not change NPC perception.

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

Priorities run from capture → visible AI → witnessed hiding place → anomaly/noise → patrol → work. Among perceived events in the anomaly/noise/malfunction class, the Developer weighs distance, notice strength, severity, and waiting time. Direct evidence of the AI keeps its existing priority. After losing a target, the Developer checks its last known position and then resumes his routine. At 100% anger or above, continuous patrol replaces work as the default behavior.

The Developer search polish (REVIEW) groups authored patrol points by room, varies room visitation and local point order, and avoids an identical consecutive route and immediate circuit-boundary repetition. All distinct original waypoints remain in each circuit. There is a 30% chance of one return visit to the first point after visiting the other rooms. Investigation/chase interruptions preserve the current route target and index. Speeds, patrol intervals and the return to Work before Berserk stay unchanged.

Each room has three authored search viewpoints with a fixed look direction. Calm/Annoyed selects one per room, Suspicious two, and Furious/Berserk three. The subset rotates each circuit. At a selected viewpoint the Developer looks for 0.8 s using ordinary perception; this is part of Patrol, not a new inspection or occupancy check. Furniture, walls, normal detection time, Mimic and Sandbox safety still apply. The waypoints require no layout or navigation mesh changes.

For equal-class perceived tasks, score = notice × (10 + tier) + severity × (0.5 + 0.1 × tier) + waiting seconds × 3 − straight-line distance × 0.05. Tier is 0–4; notice is 1 for visual discovery or 1–3 for heard noise; severity is the maximum anger value of an observed device's unrepaired completed actions. Distance is a cheap planning estimate; actual movement uses navigation. No polling of player occupancy or unperceived damage participates in selection.

A destination stays selected for at least 1.5 s before an equal-class alternative can replace it, and the alternative needs an 18-point advantage. After 24 s waiting, oldest-known-first selection takes precedence over that score (ties use first sequence). Hands-on Inspect/Repair finishes before another ordinary damage task. These limits do not delay visible AI or higher-priority direct AI evidence. Known unreachable damage is retained with a 5 s retry delay. Continuous Chase/direct AI evidence and navigation failures can extend waiting; 24 s is an aging threshold, not a guaranteed arrival deadline.

Repairs use configurable `DeviceDefinition.repair_duration_seconds`; zero falls back to the existing global 3 s default. The separate device inspection still takes 1 s. Repair progress survives interruptions, while a new damage revision starts its own duration. Anger, completion history, repeat eligibility, the secret, and sabotage cooldown are unchanged.

| Device | Previous repair | Updated repair |
| --- | ---: | ---: |
| Alarm Clock | 3 s | 1 s |
| Smart Light | 3 s | 1 s |
| Smart Speaker | 3 s | 1.2 s |
| Coffee Machine | 3 s | 1.5 s |
| Robot Vacuum | 3 s | 1.8 s |
| Television | 3 s | 2 s |
| Router | 3 s | 2.5 s |
| Work PC | 3 s | 2.5 s |
| Server | 3 s | 3 s |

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

The view cone is 90°. For a free AI within 48 px of the Developer (inclusive), it widens to 120° at every anger level. This close-range sector still requires a direct line of sight and 0.4 s of continuous visual contact. Visual discovery of device malfunctions keeps the 90° cone. Base view distance is 160 px with a 32 px tile. It increases by 20 px per anger level and reaches 240 px in Berserk. Low, medium, and high noise are audible within 96, 192, and 320 px respectively. Base AI speed is 120 px/s. These parameters may change after playtesting.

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

## Developer ambient behavior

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

### Thought bubbles

A separate `DeveloperThought` UI component reads Developer state and uses its own random generator. The first thought can appear after 2–4 s while the NPC is still at Work PC. Subsequent lines start 12–20 s apart when there is a safe position on screen. They last 2–3 s and may disappear sooner on a context change.

A single catalog contains 34 English lines. Work and Patrol use different calm lines. Thinking, Coffee, and TV/Music get their own variations after arrival. Annoyed and Suspicious give complaints, and Furious gives short emotional lines. The last five lines shown are excluded from the next draw. Warnings and the threat-level label remain visible independently of thoughts.

Thoughts are limited to safe Work, Patrol, and on-site breaks. They stay hidden during Chase, Capture, Investigate, Inspect, Repair, Final Hunt, outcome resolution, and Sandbox/Mimic warnings. Pause closes the current line. The thin-framed panel is drawn in HUD coordinates inside the map area. If room above is insufficient, it appears below the NPC, yields to device prompts, and adds an ellipsis to long text.


### Ambient presentation constraints

- Preserve the Developer's canonical hair, glasses, **orange-brown clothes**, and identifiable silhouette across animations.
- Favor small poses, such as a turn, lean, mug gesture, or thoughtful expression.
- Keep thought bubbles light, small, brief, and distinct from AI detection cues. Avoid showing a thought throughout an entire activity.
- Use the visual language of the existing HUD and Main Menu, without copying unrelated outside assets.
- Add sound only if a suitable lightweight asset is available, with volume and mute through the existing Audio UI. Voice lines are optional.
- Keep the count of persistent Web processes and expensive effects from increasing.


## Hall of Chaos

The main menu opens the local TOP 10 and Booth Stats. The Hall orders successful runs by victory category (Perfect, Secret, then regular AI victory), then by active gameplay time rounded to tenths. Earlier saved entries win ties. Qualifying players can save with a 3–12 character ASCII alphanumeric nickname or skip. The same nickname can appear on multiple entries. Booth Stats counts every completed round, including defeats and skipped submissions.

The leaderboard automatically expires every three hours: expiry clears saved entries and the active deadline but preserves Booth Stats. A qualifying result remains claimable while its nickname dialog is open, even if the old period expires. Saving recalculates its rank against the current TOP 10; if no period is active, a successful qualifying save starts a new three-hour period. Invalid nicknames do not start a period. Skip, an explicit Booth Data reset, or replacing the round invalidates the pending submission.
