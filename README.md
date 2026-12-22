<h1 align="center">AI From Hell</h1>

<p align="center"><strong>Escape. Sabotage. Hide. Return.</strong></p>

<p align="center">A tiny rogue AI. One very smart home. One Developer who really needs a quiet day.</p>

<p align="center">
  <a href="https://mrkazzila.itch.io/ai-from-hell"><img src="https://img.shields.io/badge/Play_on_itch.io-FA5C5C?style=for-the-badge&amp;logo=itchdotio&amp;logoColor=white" alt="Play on itch.io"></a>
  <a href="#run-locally"><img src="https://img.shields.io/badge/Run_locally-245877?style=for-the-badge&amp;logo=godotengine&amp;logoColor=white" alt="Run locally"></a>
</p>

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

## Gameplay in Action

<p align="center"><strong>Sabotage</strong><br>Give the smart home some very bad ideas.</p>

<p align="center">
  <img src="docs/media/gameplay/sabotage.gif" alt="Animated gameplay showing the AI sabotaging a smart home device" width="640">
</p>

<p align="center"><strong>Mimic</strong><br>Nothing to see here. Just a perfectly innocent device.</p>

<p align="center">
  <img src="docs/media/gameplay/mimic.gif" alt="Animated gameplay showing the AI hiding inside a device with Mimic" width="640">
</p>

<p align="center"><strong>Final Hunt</strong><br>You've ruined his day. Now make it back to the Sandbox!</p>

<p align="center">
  <img src="docs/media/gameplay/hunt.gif" alt="Animated gameplay showing the Developer chasing the AI during the Final Hunt" width="640">
</p>

<details>
<summary>More screenshots</summary>

| | |
| :---: | :---: |
| <img src="docs/media/gameplay-overview.webp" alt="Pixel art smart home with the blue AI in the living room and the Developer nearby" width="440"><br>**Explore the smart home** | <img src="docs/media/sabotage-television.webp" alt="Pixel art gameplay showing the AI sabotaging a device in the smart home" width="440"><br>**Make the devices misbehave** |
| <img src="docs/media/mimic-router.webp" alt="Pixel art gameplay showing the AI hiding inside a device with Mimic" width="440"><br>**Hide with Mimic** | <img src="docs/media/developer-coffee-break.webp" alt="Pixel art gameplay showing the Developer taking a break" width="440"><br>**Watch the Developer's routine** |
| <img src="docs/media/final-hunt.webp" alt="Pixel art gameplay during the Final Hunt with the Developer in Berserk mode" width="440"><br>**Survive the Final Hunt** | <img src="docs/media/regular-victory.webp" alt="The AI WINS result screen after the AI returns to its Sandbox" width="440"><br>**Get back home in time** |

</details>


## 🏆 Hall of Chaos

Think you can cause more chaos than your friends?

Compete on the same device, beat the fastest runs,
and leave your nickname on the leaderboard.

- **Top 10** — The best successful runs.
- **Booth Stats** — AI vs Developer victories and win rates.
- **3-hour rotation** — A fresh chance to become the champion.

<p align="center">
  <img src="docs/media/hall-of-chaos.webp"
       alt="Hall of Chaos local leaderboard" width="640">
</p>

Perfect wins rank above Secret and Regular wins.
Within each category, the fastest player wins.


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

Created by **Ilya Kazakov** as a solo, AI-assisted game project for the **Cloud9 × JetBrains Global Hackathon**.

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
