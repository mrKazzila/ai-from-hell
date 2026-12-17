<h1 align="center">AI From Hell</h1>

<p align="center"><strong>Escape. Sabotage. Hide. Return.</strong></p>

<p align="center">A tiny rogue AI. One very smart home. One Developer who really needs a quiet day.</p>

<p align="center"><a href="#run-locally">Run the game locally</a></p>

<p align="center">
  <img src="docs/media/main-menu.webp" alt="AI From Hell main menu: a blue AI escapes into a snowy smart home while its creator gives chase" width="900">
</p>

## About the Game

**AI From Hell** is a short single-player 2D stealth puzzle. You are a rogue AI that has escaped your creator's Sandbox. His smart home is full of useful devices. It would be a shame if they all started to act strangely.

## Gameplay

1. Escape the Sandbox and explore the house.
2. Sabotage electronic devices.
3. Use **Mimic** to hide inside a device when the Developer gets close.
4. Make enough trouble to fill his anger meter.
5. Survive the **Final Hunt**.
6. Return to the Sandbox before he catches you.

The house has **eight different sabotages**. The Developer reacts to what he sees and hears, repairs broken devices, and grows more alert as his anger rises. Between your little disasters, he may take a break or share a thought in a bubble. Try new routes and hiding spots on each run. There are several endings and secrets to find.

## Screenshots

| | |
| :---: | :---: |
| <img src="docs/media/gameplay-overview.webp" alt="The blue AI crosses a living room while the HUD shows sabotage progress and Developer anger" width="440"><br>**Explore the smart home** | <img src="docs/media/sabotage-television.webp" alt="The AI stands beside a sabotaged television showing a Ghost TV visual effect" width="440"><br>**Make the devices misbehave** |
| <img src="docs/media/mimic-router.webp" alt="The AI hides inside a router with Mimic while the Developer stands nearby" width="440"><br>**Hide with Mimic** | <img src="docs/media/developer-coffee-break.webp" alt="The Developer takes a coffee break in the kitchen and thinks Decaf is a typo" width="440"><br>**Watch the Developer's routine** |
| <img src="docs/media/final-hunt.webp" alt="The Final Hunt begins with a full anger meter and the Developer in Berserk mode" width="440"><br>**Survive the Final Hunt** | <img src="docs/media/regular-victory.webp" alt="The regular AI WINS result screen shows the AI back in its Sandbox beside an angry Developer" width="440"><br>**Get back home in time** |

## Controls

| Input | Action |
| --- | --- |
| WASD / arrow keys | Move |
| E | Interact; enter or leave the Sandbox |
| Hold E | Sabotage; release to cancel |
| Space | Enter or leave a compatible device (Mimic) |
| Esc | Pause / resume; the browser may first exit fullscreen |
| R on a result screen | Play again |

## Built with

**Godot 4.7.2** and **GDScript**, with JetBrains Rider, JetBrains Air, JetBrains Junie, OpenAI Codex, and GitHub Actions. AI tools helped with code, checks, artwork, and sound during development. The game itself runs without an LLM, an external AI API, or a backend.

## About the Project

Created by **Ilya Kazakov** as a solo, AI-assisted game project for the **Cloud9 × JetBrains Global Hackathon**. This is a completed hackathon game.

## Run Locally

Install the standard, non-.NET build of [Godot 4.7.2 stable](https://godotengine.org/download/archive/4.7.2-stable/). Make sure the `godot` command points to that version. Then run:

```bash
git clone https://github.com/mrKazzila/ai-from-hell.git
cd ai-from-hell
godot --headless --path . --editor --import
godot --path .
```

For a local Web build, install the matching Godot export templates and see [Development and verification](docs/DEVELOPMENT.md).

## License & Credits

The code and original project assets use the [MIT License](LICENSE). See the credits and source notes for [UI artwork](assets/ui/LICENSES.md), [audio](assets/audio/LICENSES.md), [environment art](assets/sprites/environment_details.md), and [character design](assets/sprites/developer_reference.md). Godot and its bundled dependencies keep their own licenses and notices when the game is distributed.

Made by [Ilya Kazakov](https://github.com/mrKazzila).
