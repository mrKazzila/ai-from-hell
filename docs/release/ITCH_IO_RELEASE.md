# AI from Hell — itch.io page draft

[Original in Russian](ITCH_IO_RELEASE.ru.md)

**Title:** AI from Hell  
**Short description:** A stealth puzzle about a rogue AI, a smart home, and one very patient developer.  
**Genre:** Puzzle / Stealth  
**Tags:** stealth, puzzle, top-down, singleplayer, strategy, comedy, pixel-art  
**Platform:** Desktop browser with keyboard and WebGL 2

## Page description

Make a mess. Stay unseen.

Escape the Sandbox and sabotage the smart devices in your creator's home. Hide inside appliances, learn the Developer's routines, and decide how much trouble you can get away with before the hunt begins.

- Eight devices to sabotage and multiple routes through the house.
- Hide in plain sight with Mimic, then move before the Developer investigates.
- Six endings. Some mischief rewards a closer look.

### Controls

| Input | Action |
| --- | --- |
| WASD or arrow keys | Move |
| E | Interact, including entering or leaving the Sandbox when available |
| Hold E | Complete a sabotage |
| Space | Enter or leave Mimic near a compatible device |
| Esc | Pause or resume. The browser may use the first Esc to exit fullscreen |
| R on a result screen | Play again |
| Fullscreen in the HUD | Toggle fullscreen |

### Known issues

Use a desktop Chrome or Safari browser with WebGL 2 enabled. Firefox and mobile are outside the verified browser coverage for this release. If the Fullscreen button does not switch modes, continue playing in the embedded window. The host can offer a fullscreen launch option if supported.

### Credits

Created by Ilya Kazakov for the Cloud9 × JetBrains Global Hackathon. Built with Godot Engine, Junie and Codex. Original menu and ending illustrations were created with OpenAI image generation through Codex. Original artwork, synthesized music and sound effects are distributed under the project MIT license. Godot Engine and bundled third-party notices, including font licenses, are included in the release ZIP.

## Page setup after acceptance

- Kind of game: **HTML Game**. Select the ZIP from the [checklist](RELEASE_CHECKLIST.md) and mark it as playable in the browser.
- Embed in page: **960 × 540**, the native 16:9 viewport from `project.godot`. Use Click to Play to require an explicit gesture before launch. Leave Mobile Friendly off. Check whether the host's fullscreen button covers the game's Fullscreen button in the lower-right corner.
- For a custom iframe, set `allow="fullscreen" allowfullscreen` and check that the host's Permissions Policy allows fullscreen for the game's origin. If fullscreen is blocked, the game remains playable in the iframe. A link to a standalone game page may open a new instance and leave the current round behind.
- Before opening the page to the public, use the preview to check loading, focus after Click to Play, audio, fullscreen, reaching an ending, and starting again. [itch.io HTML5 guide](https://itch.io/docs/creators/html5).

## Page images

| Purpose | File | Usage |
| --- | --- | --- |
| Cover | `build/m5-06/media/cover.jpg` | 630 × 500, crop from the approved menu |
| Click to Play background or wide banner | `build/m5-06/media/key-art.jpg` | 1280 × 720, existing menu illustration without buttons |
| Gallery | `build/m5-06/media/menu.jpg`, `gameplay.jpg` | Main menu and gameplay screenshots. Lead with the gameplay screenshot |
| Result artwork | `assets/ui/result_*.webp` | Use selectively in post-release materials. Keep secret endings out of the launch gallery |

## Licensing and provenance

The project source is distributed under the [MIT License](../../LICENSE). The repository documents the provenance of the [UI artwork](../../assets/ui/LICENSES.md), [environment sprites](../../assets/sprites/environment_details.md), [Developer artwork](../../assets/sprites/developer_reference.md), and [audio](../../assets/audio/LICENSES.md). The project ships no separate font files. The UI uses engine fonts and system fallbacks, including a request for Noto Sans. The release includes the Godot 4.7.2 license, copyright, and third-party notices for the bundled engine (`GODOT-NOTICES.txt`).
