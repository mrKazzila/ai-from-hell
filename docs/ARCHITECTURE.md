# AI from Hell — Technical Architecture

[Original in Russian](ARCHITECTURE.ru.md)

| Parameter | Value |
| --- | --- |
| Version | 0.1.0 |
| Status | Approved |
| Basis | [GDD v0.3.0](GDD.md), [MVP v0.1.0](MVP.md) |
| Engine | Godot 4, GDScript |
| Platform | Desktop Web / itch.io |
| Renderer | Compatibility |
| Model | Scene-based component architecture |

## 1. Purpose and Principles

This document defines the technical organization of AI from Hell, including repository layout, components, the round scene, state ownership, system interactions, time handling, testing, and builds.

The GDD defines gameplay rules, and the MVP defines scope and acceptance criteria. The architecture leaves approved mechanics intact. Configuration stores the numerical values from the GDD. Keep approved parameter changes in sync with the GDD.

- **Godot-native** — Build with scenes, nodes, Resources, Signals, and composition. Avoid importing a layered server architecture into the game.
- **Single responsibility** — Round rules, movement, NPC perception, interactions, content, UI, and effects each have a separate owner.
- **Local state** — Keep round-specific state within the round's scene and avoid global singletons.
- **Data-driven** — Define devices, sabotages, and difficulty parameters in typed Resources.
- **Explicit dependencies** — Pass dependencies when assembling scenes. Avoid a global EventBus, DI container, SceneTree-wide object searches, and implicit connections between sibling scenes.
- **Testability** — Test rules that require neither physics nor graphics in isolation with controllable time.
- **YAGNI** — Avoid ECS, a universal FSM framework, a network layer, plugins for planned content that does not exist, and abstractions for hypothetical multiplayer support.

## 2. Technology Stack and Project Settings

| Component | Decision |
| --- | --- |
| Engine | Standard Godot 4 without .NET, minimum 4.3. Pin the exact stable version in README at M0 |
| Language | Typed GDScript |
| IDE | JetBrains Rider. Use Godot Editor for editing scenes, importing assets, and exporting builds |
| AI tools | JetBrains Air, Junie, Codex |
| Physics | Godot 2D, 60 physics ticks/sec |
| Rendering | Compatibility, pixel art, nearest texture filtering |
| Viewport | 960 × 540, preserved aspect ratio, and Canvas Items scaling with attention to pixel art legibility |
| Tile size | 32 × 32 px |
| Navigation | NavigationRegion2D + NavigationAgent2D |
| Persistence | ConfigFile in `user://` for user settings |
| Testing | Native GDScript headless runner, integration scenes, and manual browser checks |
| Web build | Single-threaded Web export with no required external services |

All contributors and CI use the same Godot editor version and matching export templates. Check API usage against the documentation for that version. Upgrade the engine in a separate technical change and recheck exports.

## 3. Repository Structure

The Godot project lives at the repository root (`res://`). Organize files by game subsystem and keep related scenes and scripts together.

```text
.
├── project.godot
├── export_presets.cfg
├── README.md
├── AGENTS.md
├── .gitignore
├── docs/
│   ├── GDD.md
│   ├── MVP.md
│   ├── ARCHITECTURE.md
│   ├── ROADMAP.md
│   └── DEVLOG.md
├── game/
│   ├── app/
│   │   ├── app.tscn
│   │   └── app.gd
│   ├── round/
│   │   ├── round.tscn
│   │   ├── round_controller.gd
│   │   ├── round_rules.gd
│   │   ├── round_clock.gd
│   │   ├── round_result.gd
│   │   └── anger_meter.gd
│   ├── world/
│   │   ├── house/
│   │   │   ├── house.tscn
│   │   │   └── house.gd
│   │   ├── device_registry.gd
│   │   └── interaction_area.gd
│   ├── actors/
│   │   ├── ai/
│   │   │   ├── ai_agent.tscn
│   │   │   ├── ai_agent.gd
│   │   │   └── player_input.gd
│   │   └── developer/
│   │       ├── developer.tscn
│   │       ├── developer.gd
│   │       ├── developer_brain.gd
│   │       ├── perception.gd
│   │       └── investigation_event.gd
│   ├── devices/
│   │   ├── device.tscn
│   │   ├── device.gd
│   │   ├── device_definition.gd
│   │   ├── mimic_slot.gd
│   │   ├── sabotage_action.gd
│   │   └── variants/
│   ├── sandbox/
│   │   ├── sandbox.tscn
│   │   └── sandbox.gd
│   ├── config/
│   │   ├── game_balance.gd
│   │   ├── difficulty_profile.gd
│   │   └── default_balance.tres
│   ├── content/
│   │   ├── devices/
│   │   └── sabotages/
│   ├── ui/
│   │   ├── main_menu/
│   │   ├── hud/
│   │   ├── pause_menu/
│   │   ├── audio_settings/
│   │   ├── how_to_play/
│   │   ├── credits/
│   │   ├── tutorial/
│   │   └── result/
│   └── audio/
│       ├── audio_controller.gd
│       └── audio_settings_store.gd
├── assets/
│   ├── sprites/
│   ├── tilesets/
│   ├── ui/
│   ├── fonts/
│   ├── music/
│   └── sfx/
├── tests/
│   ├── runner.gd
│   ├── unit/
│   ├── integration/
│   └── fixtures/
└── build/                       # Ignored by Git
```

This is the target P0 layout. Add files as their tasks are implemented and keep empty directories and unused stubs out of commits.

Use `snake_case` for files and directories, `PascalCase` for classes and nodes, `snake_case` for methods, properties, and signals, and `UPPER_SNAKE_CASE` for constants and enum values. Use English for code, technical identifiers, MVP in-game text, and project documentation. Russian documentation originals are preserved beside the primary English files with the `.ru.md` suffix.

## 4. Scenes and Application Lifecycle

### 4.1. App — Root Scene

```text
App (Node)
├── ScreenContainer (Node)
│   └── MainMenu OR Round            # Exactly one active scene
└── AudioController (Node)           # Music and application settings
```

`App` is the Main Scene in `project.godot`. It instantiates MainMenu or a new Round through PackedScene, switches screens in response to their signals, and retains audio settings throughout the application's lifetime. Anger, capture, and sabotage calculations stay outside App.

Restart removes the entire old Round and instantiates a new one. Scene switching is deferred until the current callback finishes. Before removal, deactivate the old scene and reset `SceneTree.paused`. At most one round can be active at a time.

The MVP needs no Autoload. The root scene stays in place while screens change and passes the dependencies to its children.

### 4.2. Round — Single-Round Scene

```text
Round (Node, RoundController)
├── House (Node2D)
│   ├── Floor (TileMapLayer)
│   ├── Walls (TileMapLayer)
│   ├── Furniture (Node2D)
│   ├── NavigationRegion2D
│   ├── PatrolPoints (Node2D / Marker2D children)
│   ├── DeveloperStart (Marker2D)
│   ├── Devices (Node2D / Device children)
│   └── Sandbox (Node2D)
├── Actors (Node2D)
│   ├── AIAgent (CharacterBody2D)
│   └── Developer (CharacterBody2D)
├── Camera2D                          # RoomCamera: experimental following / fixed fallback
└── Interface (CanvasLayer)
    ├── HUD (Control)
    ├── Tutorial (Control)
    ├── PauseMenu (Control)
    └── ResultScreen (Control)
```

In the camera experiment (2026-12-03, REVIEW), Round passes a direct AI reference to `RoomCamera` after setting the spawn. `RoomCameraConfig` stores zoom, smoothing speed, house bounds, the gameplay frame, and the threshold for snapping to the new position during relocation. `CameraOverlay` in Interface masks the world below the HUD with opaque margins and draws a warning for an off-frame Developer. It reads his position without sending NPC commands. The existing CanvasLayer preserves UI scale. House and NavigationRegion2D geometry stay unchanged.

During scene assembly, `RoundController` receives node references, registers House devices, creates RoundClock / AngerMeter / RoundRules state, and connects signals. It starts the round only after the map and navigation are ready. It places the AI in the cell initially, and the Session Timer starts on the first active gameplay frame.

`House` owns geometry, spawn points, and references to interactable objects. Round state stays outside House. `Round` can use another compatible House scene when maps are added after the MVP.

## 5. Components and Responsibilities

| Component | Owns / Handles | Outside Its Responsibility | MVP |
| --- | --- | --- | --- |
| App | Menu and round switching, restart | Game rules | 08, 09 |
| RoundController | Command processing order, mechanic coordination, recording the outcome | Rendering, navigation algorithm | 02–09 |
| RoundRules | Outcome condition checks and event conflict resolution | Scenes, input, graphics | 08 |
| RoundClock | Active time and global and final countdowns | Local device timers | 08 |
| AngerMeter | Anger, current level, and crossing the threshold | NPC behavior | 06 |
| House / DeviceRegistry | Map, ordered object registry, and finding an available device | Awarding anger, NPC decision-making | 01, 03 |
| AIAgent | Position, form, movement, available actions, and progress on the current action | Round outcome | 02 |
| PlayerInput | Translating InputMap actions into intents | Changing gameplay state | 02 |
| Sandbox | Shelter limit, re-entry cooldown, and exit points | Deciding victory | 03 |
| Device / MimicSlot | Device state, one-time actions, suspicion, cooldown, and time inside | Overall anger, NPC route selection | 04, 05 |
| Developer / DeveloperBrain | NPC state, task priorities, movement, and inspection | Direct changes to the AI or round outcome | 07 |
| Perception | Visibility, noise, anomaly, and contact checks | Using the hidden position to make decisions | 07 |
| HUD / menus / Tutorial / Result | Rendering state and user commands | Changing game rules | 09 |
| AudioController / AudioSettingsStore | Audio buses, music, settings, and persistence | Gameplay noise | 09, 10 |

`RoundRules`, `RoundClock`, `AngerMeter`, `DeveloperBrain`, and outcome data use typed `RefCounted` classes with no direct dependency on SceneTree. Other components use Godot Nodes or Resources according to their responsibilities. FSM transitions do not need a class hierarchy with one class per state.

## 6. Component Interactions

```mermaid
flowchart TD
    APP[App] --> ROUND[RoundController]
    APP --> AUDIO[AudioController]
    INPUT[PlayerInput] --> ROUND
    UI[HUD / Menus] -->|Commands| ROUND
    ROUND --> CLOCK[RoundClock]
    ROUND --> RULES[RoundRules]
    ROUND --> ANGER[AngerMeter]
    ROUND --> AI[AIAgent]
    ROUND --> SB[Sandbox]
    ROUND --> HOUSE[House / DeviceRegistry]
    HOUSE --> DEVICES[Device / MimicSlot]
    ROUND --> NPC[Developer]
    NPC --> BRAIN[DeveloperBrain]
    NPC --> PER[Perception]
    ROUND -.->|State notifications| UI
    ROUND -.->|Presentation events| AUDIO
```

Use direct calls for targeted commands and operations that return results, such as entering a device, testing a condition, awarding anger, or checking interaction availability. Use Signals for notifications after state changes and for UI commands. Signal handlers must follow RoundController rules.

The controller gathers and resolves critical events (capture, sabotage completion, Sandbox entry requests, and timer expiry) in a defined order. Individual Signal handlers have no authority to end the round.

### 6.1. Core Operation Contracts

The public names and signatures below define subsystem interfaces. The corresponding tasks implement internal methods. A `bool` indicates whether the operation succeeded after precondition checks.

| Owner | Operation | Purpose |
| --- | --- | --- |
| RoundController | `start_round()`, `request_pause()`, `request_resume()` | Manage the lifecycle |
| RoundController | `request_interaction()`, `request_mimic()` | Process an intent in the current state |
| RoundClock | `advance(delta: float)`, `start_final_hunt()` | Advance gameplay time. Final Hunt starts once |
| AngerMeter | `add_anger(amount: int) -> bool`, `add_secret_bonus(amount: int) -> bool` | Regular anger is capped at win_threshold and returns whether this is the first time reaching it. The secret checks the threshold and one-time use, records secret_completed, and caps the total at max_anger |
| RoundRules | `resolve_outcome(...)` | Choose a mutually exclusive outcome based on the state snapshot and frame events |
| Sandbox | `can_enter(final_hunt: bool) -> bool`, `begin_visit()`, `end_visit()` | Check the cooldown and track the visit |
| DeviceRegistry (`House` in M3) | `find_relocation_target(origin: Vector2, excluded_device_id: StringName, agent: AIAgent) -> Device` | Nearest eligible hiding place or `null`. An empty ID excludes no device. The agent provides the exit geometry check. |
| Device | `get_next_sabotage() -> SabotageAction`, `complete_sabotage(action_id: StringName) -> bool` | Get the next allowed action and record one-time completion |
| MimicSlot | `can_enter() -> bool`, `enter()`, `leave()`, `advance(delta: float, berserk: bool)` | Manage occupancy, time, suspicion, and cooldown |
| DeveloperBrain | `observe(...)`, `choose_task(...)` | Choose a task based on available observations and difficulty settings |

The component owner applies state changes on command from the coordinator. Pass typed scene references and keep child-node paths internal to each scene.

### 6.2. Events and Signals

| Source | Signal / Event | Data | Recipient |
| --- | --- | --- | --- |
| MainMenu | `play_requested` | — | App |
| PauseMenu | `resume_requested` | — | RoundController |
| ResultScreen | `restart_requested`, `main_menu_requested` | — | App via Round |
| Round | `anger_changed` | value, tier | HUD |
| Round | `final_hunt_started` | duration | HUD, Sandbox presentation, Audio |
| Round | `sabotage_completed` | device_id, action_id | Presentation, HUD, Audio |
| Round | `agent_location_changed` | location_kind, device_id | HUD, presentation |
| Round | `detection_changed` | detected | HUD, presentation |
| Round | `round_finished` | RoundResult | ResultScreen, Audio |
| Device / NPC (local events) | noise, anomaly, witnessed entry, capture | type, coordinates, device_id if applicable | RoundController → DeveloperBrain or RoundRules as appropriate |

Signals do not carry every timer value each frame. The HUD receives visible values from a restricted, read-only snapshot of the controller. The snapshot omits the hidden Session Timer from the in-game HUD. Give each new subscriber the initial snapshot after connection so it need not wait for the next update.

## 7. Round and Player States

### 7.1. Round lifecycle

```mermaid
stateDiagram-v2
    [*] --> Ready
    Ready --> Active: start_round
    Active --> FinalHunt: anger crosses 100
    Active --> Resolving: capture / session timeout
    FinalHunt --> Resolving: voluntary return / capture / timeout
    Resolving --> Finished: result presentation ready
    Finished --> [*]: restart / main menu
```

`Ready` is used only for initialization. `Active` includes the starting cell, free movement, and temporary hiding places. `FinalHunt` is a separate phase with Berserk modifiers. `Resolving` records the outcome and locks gameplay input and simulation, leaving room only for a brief visual presentation of capture or automatic containment. `Finished` represents the results screen. Pause is an independent SceneTree state and leaves the round phase intact.

`RoundResult` is created once and contains `outcome`, `anger`, `completed_sabotages_count`, `secret_completed`, and `elapsed_seconds`. The outcome type is an enum with `AI_WINS`, `SECRET_WIN`, `PERFECT_WIN`, `AGENT_CAPTURED`, `EMERGENCY_CONTAINMENT`, and `SESSION_EXPIRED`. The UI maps values to the corresponding GDD title, message, and presentation. Once recorded, the outcome is immutable.

### 7.2. AI Agent

Split player state into two independent parts to support sabotage both in free form and from a hiding place.

- `location_state`: `IN_SANDBOX`, `FREE`, `POSSESSED`, `CAPTURED`.
- `current_action`: `NONE` or `SABOTAGING` with the current sabotage data and elapsed time.

The GDD's `SABOTAGING` is an active action layered over location state. Completing or cancelling it must leave the agent inside the device if it is already there.

```mermaid
stateDiagram-v2
    [*] --> InSandbox
    InSandbox --> Free: voluntary escape / exit
    InSandbox --> Possessed: forced relocation
    Free --> InSandbox: voluntary entry
    Free --> Possessed: enter device
    Possessed --> Free: voluntary / forced exit
    Free --> Captured: contact capture
    Possessed --> Captured: inspection completed
    Captured --> InSandbox: result presentation
```

If no eligible device is available, forced relocation uses `IN_SANDBOX → FREE`. Automatic containment on timeout puts the agent in the cell only after recording the outcome, without triggering a new win check.

There is at most one current MimicSlot. The agent is hidden in `POSSESSED` and has no active physics body for capture in free form. `IN_SANDBOX` protects against the NPC, and `CAPTURED` blocks all gameplay commands. A single state transition method changes collision mask, visibility, movement, and input. Exiting uses a validated spawn point next to the object.

### 7.3. NPC FSM

`DeveloperBrain` uses an enum and explicit transitions for `WORK`, `PATROL`, `INVESTIGATE`, `INSPECT`, `CHASE`, and `CAPTURE`. The anger level is a parameter of the same FSM.

```mermaid
stateDiagram-v2
    [*] --> Work
    Work --> Patrol: patrol due
    Work --> Investigate: noise / anomaly
    Patrol --> Investigate: event
    Investigate --> Inspect: device reached
    Investigate --> Patrol: location checked
    Inspect --> Patrol: empty inspection
    Work --> Chase: detected
    Patrol --> Chase: detected
    Investigate --> Chase: detected
    Inspect --> Chase: detected
    Chase --> Investigate: lost sight / witnessed possession
    Chase --> Patrol: known sandbox entry
    Chase --> Capture: contact
    Inspect --> Capture: occupied device
    Capture --> [*]
    Patrol --> Work: routine finished / non-Berserk
```

The diagram shows the main transitions. In any active phase, a higher-priority task can interrupt the current one except after capture is confirmed. On resuming normal behavior, the current anger level determines Work or Patrol. Berserk disables Work and the wait before a new patrol. After losing visual contact, the NPC uses the last observed position instead of tracking the player's current one.

`GameBalance.initial_patrol_delay_seconds` sets the first patrol delay (5 s). Developer passes it to `DeveloperBrain.start()`. Brain counts time only in Work through the shared gameplay step and uses the shorter of the initial delay and the current DifficultyProfile interval. Starting the first patrol clears the initial limit. A new `start()` restores it. No separate Timer or mutation of shared Resources is used.

## 8. Game World, Physics, and Controls

### 8.1. Map and Collisions

Build the map in the Godot editor from `TileMapLayer`, `TileSet`, and separate furniture and device scenes. The navigation polygon in `NavigationRegion2D` matches actual passages and static obstacles. Define interaction points with `Marker2D` and `Area2D`. The NPC can reach device inspection points from outside the object's collision shape.

| Physics layer | Index | Role |
| --- | ---: | --- |
| WorldSolid | 1 | Walls and solid furniture |
| Player | 2 | Physics body of the free AI |
| Developer | 3 | NPC physics body |
| Interaction | 4 | Sandbox and device interaction areas |
| VisionBlocker | 5 | Opaque obstacles (in addition to WorldSolid where needed) |

Both characters collide with WorldSolid and can pass each other's physics bodies. A separate distance and obstruction check determines capture. Sight rays check VisionBlocker. Impassable opaque walls belong to the relevant layers. A hidden AI stays outside the Player physics layer until exit.

### 8.2. InputMap

| Action | Purpose |
| --- | --- |
| `move_left`, `move_right`, `move_up`, `move_down` | WASD / arrow keys |
| `interact` | E for Sandbox or starting/holding sabotage |
| `mimic` | Space to enter/exit a device |
| `pause` | Esc |
| `restart` | R on the results screen |

`PlayerInput` collects intents. Compute movement with `Input.get_vector()` and apply `CharacterBody2D.move_and_slide()` in the physics step. Free movement is locked during `SABOTAGING`, `POSSESSED`, and `CAPTURED`. Inside the starting cell, the AI can move toward the exit. During temporary shelter, interaction is available from the safe area.

Among available objects, select by distance to the interaction point. Use a stable ID to break ties. Test availability separately for E and Space. Holding E locks the specific device and action until completion or cancellation. Pressing E to enter or exit the cell does not start the next sabotage on the same hold. A new command requires a new press. Modals consume gameplay input.

## 9. Perception, Developer NPC, and Navigation

`Developer` consists of CharacterBody2D, Sprite/Animation, NavigationAgent2D, and the `Perception` component. `DeveloperBrain` receives observations and the difficulty profile and chooses an intent. It has no reference to the player's hidden runtime state.

### 9.1. Perception

- For the visible AI, check distance, angle against the NPC's facing direction, and a direct line to the AI with `PhysicsDirectSpaceState2D.intersect_ray()` in the physics step. Detection requires 0.4 s of continuous contact. Losing contact before the threshold resets accumulated time.
- The last known position updates only while the NPC observes the AI. After contact is lost, the NPC investigates the saved position. If the NPC sees the AI enter Mimic, the witnessed-device event is generated before the AI body is hidden.
- Gameplay noise is an `InvestigationEvent` with type, source, coordinates, and active time/sequence number. Low, medium, and high noise use configured radii. Check the NPC's position at the time of the event. Noise sends no free agent coordinates.
- Noisy malfunctions repeat their signal according to `GameBalance.malfunction_noise_interval_seconds` (4 s). `Device.get_malfunction_noise_level()` returns the maximum level among completed, unrepaired sabotages and NONE after repair. Developer tracks a separate perception counter per source and updates it only in `advance_step(delta)`. When the counter expires, check normal audibility through `report_noise` and convert the event to MALFUNCTION with an approach point. A known task for the device is not updated. Publish at most one repeat event per source each step and skip any missed intervals. Clear counters when a noisy malfunction is no longer present and on `start_at`. Pause and results do not update them. The gameplay signals are independent of audio mixing and visual effects.
- An anomaly crossing 100% suspicion creates an event to inspect the specific device. Staying at 100% does not repeat the event each frame. Crossing the threshold again can create a new inspection.
- Capture of a free AI requires being within capture distance and having no opaque/solid obstacle. Confirmed physical contact can capture the AI even before accumulated visual contact reaches the detection threshold.
- Device occupancy is checked only after completing a real inspection of that device. The NPC does not poll all devices for AI occupancy while planning a route.

### 9.2. NPC Tasks

GDD priorities are capture → visible AI → witnessed hiding place → anomaly/noise → patrol → work. Among events of equal priority, choose the more recent one. If times tie, take the higher sequence number. Merge duplicate pending events of the same type from the same source and remove completed investigations. An inspection in progress does not automatically end when the AI exits a device.

Patrol uses the set of Marker2D positions defined in House. DeveloperBrain copies distinct positions and shuffles them before each new circuit using Fisher–Yates and its own RandomNumberGenerator, independent of visual effects. Each circuit visits every position once. With more than one position, the first point differs from the last point in the preceding circuit. Identical coordinates are merged. Interruptions preserve the current target and index, so the circuit resumes without reshuffling. Unreachable points are skipped. Intervals and speed come from `DifficultyProfile`. Inspection starts when the NPC reaches the device's authored approach point and lasts 1 s. Speed is zero in Work and Inspect. If a target is unreachable, the NPC abandons the invalid task and switches to an accessible patrol point. Fix incorrect geometry during map development.

### 9.3. Navigation

Set `NavigationAgent2D.target_position` when the task changes or the observed target moves significantly. After map synchronization, call `get_next_path_position()` once per active navigation physics step. NavigationAgent2D supplies the path and CharacterBody2D handles actual movement. Do not request targets before NavigationServer is ready. Avoidance is disabled for one NPC on a static map. An unreachable path never causes the NPC to teleport or move through walls.

## 10. Data-Driven Devices and Configuration

### 10.1. Resources and Runtime State

`GameBalance`, `DifficultyProfile`, `DeviceDefinition`, and `SabotageAction` inherit `Resource`. `.tres` files hold data that remains immutable during a round. Resources can be shared across scenes. Never write variable suspicion, completed actions, or cooldowns to shared configuration. Each runtime value belongs to a Node instance or a local RefCounted.

| Resource | Fields |
| --- | --- |
| GameBalance | `player_speed`, `anger_win_threshold`, `anger_max`, `session_duration`, `final_hunt_duration`, `sandbox_duration`, `sandbox_cooldown`, `sandbox_warning`, `mimic_duration`, `mimic_berserk_duration`, `mimic_cooldown`, `mimic_warning`, `suspicion_decay_per_second`, `berserk_suspicion_multiplier`, `noise_radii`, `difficulty_profiles`, `malfunction_noise_interval_seconds` |
| DifficultyProfile | `anger_min`, `move_speed_multiplier`, `chase_speed_multiplier`, `patrol_interval`, `vision_distance`, `vision_angle`, `detection_duration`, `capture_distance`, `inspection_duration` |
| DeviceDefinition | `device_type`, `display_name`, `supports_mimic`, `seconds_to_full_suspicion`, `sabotages: Array[SabotageAction]`, references to visual/audio assets |
| SabotageAction | `kind: Kind { ORDINARY, SECRET }`, `action_id`, `display_name`, `anger_gain`, `noise_level`, `duration`, `effect_id` |

The P0 catalog contains eight regular SabotageActions, one secret SabotageAction, and five Mimic-enabled devices as specified by the GDD. `default_balance.tres` contains the approved initial values. Test scenarios use separate Resources in `tests/fixtures/` and leave the release configuration intact.

Validate content before running tests to catch duplicate IDs, negative values, missing scenes or approach points, invalid thresholds, anger totals that differ from the GDD, and missing required devices.

### 10.2. Device Composition

```text
Device (Node2D)
├── Sprite2D / AnimatedSprite2D
├── InteractionArea (Area2D)
│   └── CollisionShape2D
├── ExitPoint (Marker2D)
├── InspectPoint (Marker2D)
├── MimicSlot (Node)                  # Only present in the five P0 hiding places
└── Effects (Node2D)
```

Each Device has a unique `device_id` (StringName) assigned in House, a DeviceDefinition reference, a set of completed IDs, and an index for the next sabotage. One-time completion checks the ID and availability and records the action before publishing events. RoundController then awards anger and sends gameplay noise to the NPC. The visual effect selected by `effect_id` contains no anger rules.

One base Device scene is reused for the Router, PC, Smart Speaker, Television, Alarm Clock, and other devices. Use scene variants only for differences in geometry, animation, or approach points. The Server has only Drop the Database. Smart Light has Disco Lights without Mimic. Router has the Dial Up secret and its existing Mimic ability. In P0, the Robot Vacuum is a sabotage source and does not provide mobile hiding.

At the start of Final Hunt, RoundController passes `secret_unlocked` to Device instances and leaves Resources unchanged. Device checks the lock in `get_next_sabotage()` and `complete_sabotage()`, including for direct calls. `AngerMeter.secret_completed` stores the confirmed bonus for the current round. RoundRules receives this bool and the number of completed regular actions. With 7/8 it assigns SECRET_WIN, and with 8/8 it assigns PERFECT_WIN. The regular count excludes the secret.

RoundController updates the cue repeat counter in the gameplay step using `DeviceDefinition.secret_cue_interval` (4 s). The `audio_cue_requested(SECRET)` signal plays the original synthesized sound through SFX. `stop_secret_cue_requested` stops it after completion or the result. App connects the signals to AudioController. A separate Pausable player lets important SFX keep their channels. The cue does not invoke `report_noise` or inspection. Device renders it separately from Mimic. Repair applies only to completed sabotages.

### 10.3. MimicSlot

MimicSlot tracks occupancy, accumulated stay time, suspicion, remaining cooldown, and warning state. Suspicion rises at `100 / seconds_to_full_suspicion` percentage points/s, multiplied by the Berserk factor when applicable. Empty devices lose suspicion at 10 percentage points/s down to zero. Re-entering keeps the remaining suspicion.

On phase change, RoundController passes the new Mimic profile immediately and retains accumulated time. If the limit is already exhausted, force exit and cancel any pending sabotage. If expiry coincides with an unfinished action, exit takes priority. A previously recorded sabotage remains recorded.

DeviceRegistry stores devices in the explicit stable order configured in House and can find the nearest available hiding place for forced relocation. It uses Euclidean distance in map coordinates, since the transfer is digital and needs no walking route. Exclude devices without Mimic, under inspection, or on cooldown. Break ties by registration order. If no candidate remains, use the Sandbox exit point.

## 11. Time, Processing Order, and Ending the Round

### 11.1. Timer Ownership

Game rules use numeric counters advanced by a controlled `delta` in the physics step. Avoid system time, separate asynchronous `await` calls for gameplay deadlines, and Timer signal chains that can end the round in an undefined order.

| Timer | Owner | Initial Value / Rule |
| --- | --- | --- |
| Session Timer | RoundClock | 360 s from round start |
| Final Hunt | RoundClock | 25 s on first crossing 100% |
| Sandbox stay / reentry | Sandbox | 30 s / 10 s |
| Mimic stay / reentry | MimicSlot | 15 s (5 s in Berserk) / 3 s |
| Sabotage progress | AIAgent.current_action | From SabotageAction |
| Detection / inspection / patrol | Perception / DeveloperBrain | From DifficultyProfile |
| Repeating malfunction signal | Developer, separate counter per source | GameBalance.malfunction_noise_interval_seconds, 4 s |

Clamp counters to allowed ranges. Only Session Timer and Final Hunt can end a round on timeout. Pause freezes the entire game simulation, including local counters and action progress. The hidden Session Timer measures active gameplay time independent of the tab's wall-clock time. The duration on the results screen also uses accumulated active time.

### 11.2. Physics Step

RoundController is the sole entry point for the gameplay tick. Components expose step methods and keep those counters out of parallel `_process` and `_physics_process` updates. Visual nodes can animate independently while leaving gameplay rules intact.

A physics frame follows this simplified order.

1. Check the phase and ensure the round is unpaused and has no recorded outcome. Update round counters. If a global deadline expires, record the outcome and stop the gameplay step.
2. Advance local counters and apply shelter limits and cooldowns that have expired. Forced exit cancels any unfinished sabotage. Gather player intents.
3. Update free movement and physics position. Gather NPC observations, choose a task, and advance NPC movement or inspection. Collect capture candidates using the current physics state. NPC navigation never uses the hidden AI's position.
4. If capture is confirmed and the agent has yet to reach the Sandbox, record the loss before processing voluntary entries and new sabotages. Otherwise process entry/exit commands and the sabotage action, checking that the current action remains valid before completion.
5. Record a successful sabotage once, award anger, and process crossing 100% in the same step. Start Final Hunt without subtracting time already elapsed in the current step. Apply the Berserk profile immediately, including the reduced limit for an active Mimic. Queue noise events for the NPC's next step.
6. On confirmed voluntary entry into the Sandbox before both deadlines, check win conditions. Entry below 100% starts temporary shelter. Entry after the threshold immediately records a regular or Perfect Win. Publish notification signals after changing state.

A step allows only one mutually exclusive interaction command. E takes priority over a new Space entry. Final Hunt bypasses the Sandbox's temporary entry lockout. When multiple outcome causes are recorded at once, use the single rule below. Subscribers cannot override it.

### 11.3. Outcome Priority

| Priority | Condition | Outcome |
| ---: | --- | --- |
| 1 | Session Timer reached zero | SESSION_EXPIRED |
| 2 | Final Hunt reached zero | EMERGENCY_CONTAINMENT |
| 3 | Agent capture confirmed outside the Sandbox | AGENT_CAPTURED |
| 4 | Voluntary entry before the deadlines, 115% anger, secret_completed, 8/8 regular sabotages | PERFECT_WIN |
| 5 | Voluntary entry before the deadlines, 115% anger, secret_completed, 7/8 regular sabotages | SECRET_WIN |
| 6 | Voluntary entry before the deadlines, at least 100% anger, no secret | AI_WINS |

The order follows the GDD's deadline and safe-entry rules. When a deadline and capture coincide in a single physics frame, prioritize the deadline as a technical rule for a race the GDD does not otherwise specify. A recorded outcome takes precedence over any subsequent event. Sandbox protection starts when voluntary entry is confirmed.

On capture, RoundController atomically records the outcome, moves the AI into Captured, disables gameplay updates, and permits a short visual return sequence. The NPC follows a route to the cell as part of the outcome presentation, without new inspections, sabotages, or round timers. ResultScreen opens even if the sequence fails. On timeout, emergency containment moves the agent to the cell. Neither transition counts as voluntary entry.

## 12. UI, Pause, and Audio

### 12.1. Presentation

The interface uses `Control`, `Container`, `CanvasLayer`, `Theme`, and Signals. MainMenu, PauseMenu, AudioSettings, HowToPlay, Credits, HUD, Tutorial, and ResultScreen are separate scenes. ResultScreen reuses one layout and chooses one of five visual treatments based on RoundResult. The gameplay scene stays shared across all five treatments.

The HUD reads only displayable data from the snapshot. completed_sabotages/total_sabotages cover regular actions, and secret_completed appears as a separate icon only after completion. RoundResult stores the regular count and secret_completed separately. The 0–115% scale distinguishes the segment after 100%. The Final Hunt replaces the normal objective with a countdown and cell icon, with no arrows or direct text telling the player to return. The object highlight matches the selected action. Tutorial gives context-sensitive hints without revealing the final goal directly.

### 12.2. Pause

`RoundController` sets `get_tree().paused = true`. Gameplay nodes inherit Pausable. PauseMenu and its AudioSettings child use When Paused, while the handler for opening pause is available during play. The root App and audio controller run in Always mode. The game subtree stays Pausable because Round sets that mode explicitly. Resume and screen changes go through the relevant App/RoundController commands. Pause preserves the gameplay phase and elapsed time.

Signals still arrive during pause, so every command that changes gameplay state checks both phase and pause state. Visual callbacks never resume play implicitly. Closing AudioSettings from pause returns to PauseMenu and keeps the round paused.

### 12.3. Audio

| Bus | Purpose |
| --- | --- |
| Master | Main audio bus |
| Music | Background music |
| SFX | Action and gameplay event sounds |

AudioController mutes the relevant buses through AudioServer. `AudioSettingsStore` loads and saves `music_enabled` and `sfx_enabled` in `user://settings.cfg` through ConfigFile. Both default to enabled. Write errors or unavailable storage do not block play. The running application keeps the values in memory. Browser playback begins after a user interaction such as Play or another button, subject to the browser's autoplay policy.

Gameplay noise is independent of AudioStreamPlayer, volume, mute, and audio file availability. Perception handles a gameplay event, while the sound effect presents the same game action to the player.

## 13. Testing

### 13.1. Tooling

Create a minimal GDScript test scene/runner at M0 and run it with Godot headless. No external test framework is required. The runner explicitly registers tests, provides checks that report actual and expected values, counts failures, prints a summary, and returns a nonzero exit code on failure. `assert()` alone cannot report test outcomes.

```bash
# Import assets before the first headless run
godot --headless --path . --editor --import

# Run tests once the runner is in place at M0
godot --headless --path . --script res://tests/runner.gd
```

The runner inherits SceneTree, runs unit tests directly, and runs integration scenes with the required waits for physics frames and cleanup after each scenario. Tests pass a numeric delta or a shorter configuration and skip real 360-second waits. Use the installed binary for the selected Godot version (`godot` in examples is the command on PATH).

### 13.2. Test Strategy

| Level | Coverage | MVP Reference |
| --- | --- | --- |
| Unit | Anger thresholds, one-time actions, timers, outcome rules, NPC event priorities, and configuration data | MVP-03–08 |
| Integration | Collisions, interaction selection, AI location, Mimic, inspection, navigation, pause, restart, and audio | MVP-01–10 |
| E2E | Full gameplay loop with 2 wins, 3 losses, and the remaining E2E-01–13 scenarios | MVP §6 |
| Manual playtest | Readability, spoiler-free tutorial, two winning routes, and ability to reach 115% within the time limit | MVP §7 |
| Web smoke | Launch, input, pause, audio, settings, restart, and a complete round in the published build | MVP-11 |

Required automated regressions include the following.

- The approved PERFECT WIN extension covers regular overshoot 95+15→100, all regular actions→100, rejection of early or repeat secret actions, preservation of 115 after a regular action following the secret, unchanged deadlines and Berserk after the secret, and the voluntary entry requirement. Verify cancellation, Mimic, repair, pause, Restart, muted SFX, and absence of NPC events from the cue. Concurrent events follow §11.3.
- Reaching or crossing 100% in one action starts Final Hunt once. Reaching 115% does not restart the countdown.
- A completed sabotage never awards anger twice. A cancelled sabotage awards nothing.
- Leaving Mimic before an inspection ends prevents capture through an empty device. Inspection of an occupied device captures the AI upon completion.
- Forced relocation follows selection order and fallback and never reveals the exact AI position to the NPC.
- Switching to Berserk during a Mimic stay applies the shorter limit immediately to accrued time.
- Pause freezes all game counters. Restart creates a clean state and retains audio settings.
- Entry into the Sandbox with zero on either round timer does not count. Simultaneous timeout gives SESSION_EXPIRED. Capture before safe entry takes priority.
- After any outcome, later events are ignored.

Behavior coverage matters more than a formal code coverage percentage. Game balance and browser compatibility still require final checks beyond headless tests.

## 14. Builds, Git, and Web Export

- Track `project.godot`, `.tscn`, `.tres`, scripts, original assets, `export_presets.cfg`, and the Godot-generated `.uid`/`.import` sidecars needed for stable references and import settings. Keep `.godot/`, `build/`, local IDE settings, secrets, and export credentials out of Git.
- The Web preset disables Thread Support, uses the Compatibility renderer, and requires neither GDExtension nor .NET. Name the preset `Web`. Exclude test scenes, documentation, and source files the game does not need from the export.
- Run the first Web export at M0. Before release, export again using the same Godot version and export templates.

```bash
mkdir -p build/web
godot --headless --path . --export-release Web build/web/index.html
```

Use a local HTTP server to test the files instead of opening them through `file://`. The itch.io ZIP contains `index.html` at its root and all Godot Web build files. Check the release in current Chrome, Firefox, and Safari on available desktop platforms. Actual tests establish compatibility. CI can run import, headless tests, and Web export. The Roadmap defines the specific provider and configuration.

Record asset licenses and sources as assets are added, and include required attribution in Credits. The game requires no external API or backend. All sabotages and devices are simulations within the game world.

## 15. Extensibility Without Premature Abstraction

| Change After P0 | Extension Point |
| --- | --- |
| New stationary device | DeviceDefinition + Device scene variant + placement in House |
| New sabotage | SabotageAction resource, effect, and approved balance |
| New map | Compatible House scene with navigation, Sandbox, devices, and patrol points |
| Mobile Mimic | Device movement component and exit point updates while retaining core Mimic rules |
| Additional NPC reactions | DeveloperBrain and DifficultyProfile |
| New visual effects | Presentation nodes and event subscriptions that leave round rules intact |

Adding content under the same game rules should require no rewrite of RoundRules. Detailed designs for mobile Mimic, multiple maps, and other P1 or out-of-scope features wait until P0 is ready.

## 16. Technical Milestones

| MVP Milestone | Architectural Outcome |
| --- | --- |
| M0 | Root Godot project, App, basic InputMap, minimal runner, Web preset, and first build |
| M1 | House, physics layers, AIAgent, Sandbox, and basic devices |
| M2 | RoundController, AngerMeter, RoundClock, RoundRules, basic DeveloperBrain, and outcome |
| M3 | Full Mimic and Sandbox mechanics, NPC priorities, both deadlines, coordinated tick, HUD, and regression coverage |
| M4 | All P0 content, map, 5 outcomes, UI, audio, and settings |
| M5–M6 | Integration checks, balance, Web release, and publication |

The order follows the MVP. `ROADMAP.md` details internal tasks and dependencies. At each milestone, build the minimum working component needed for the next playable build.

## 17. Architecture Decisions and Constraints

| Decision | Reason / Constraint |
| --- | --- |
| Persistent App scene with a new Round instance on restart | Simple lifecycle management and separation of session state |
| Single gameplay tick | Reproducible event priorities and controlled timers. RoundController leaves internal component algorithms to their owners |
| Enum FSM instead of a State pattern framework | Small, fixed set of NPC states |
| Two-part AI state | Sabotage retains the current hiding state |
| Resources for configuration only | No mutable state leaks between instances |
| NavigationRegion2D + NavigationAgent2D | Sufficient for a static house and one NPC. Geometry must be verified |
| Headless runner with no external addons | Few dependencies, with reliable diagnostics and exit code required |
| Single-threaded Web export | Simpler hosting, with early browser compatibility and audio checks required |

Check exact interaction-zone dimensions, navigation point arrival thresholds, and visual scale at Graybox. Pin the exact installed stable Godot version at M0. This document does not establish that any scene, script, test, or build has been implemented.

## 18. Technical References

Use the official Godot documentation for the selected engine version.

- [Scene organization](https://docs.godotengine.org/en/stable/tutorials/best_practices/scene_organization.html)
- [Resources](https://docs.godotengine.org/en/stable/tutorials/scripting/resources.html)
- [2D navigation overview](https://docs.godotengine.org/en/stable/tutorials/navigation/navigation_introduction_2d.html)
- [Pausing games and process mode](https://docs.godotengine.org/en/stable/tutorials/scripting/pausing_games.html)
- [Exporting for the Web (Godot 4.5)](https://docs.godotengine.org/en/4.5/tutorials/export/exporting_for_web.html)
- [ConfigFile](https://docs.godotengine.org/en/stable/classes/class_configfile.html)
