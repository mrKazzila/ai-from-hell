# AI From Hell

**Escape. Sabotage. Hide. Return.**

A short single-player, top-down stealth puzzle about a rogue AI in its creator's
smart home. Escape the Sandbox, sabotage electronics, and hide inside devices
while an increasingly annoyed Developer searches for you.

Created by **Ilya Kazakov** for the **Cloud9 × JetBrains Global Hackathon**.
This is a one-off hackathon project shared under the MIT License. External pull
requests and feature requests are not accepted.

## Play

Raise the Developer's anger to 100%, then return to the Sandbox before the Final
Hunt ends. Try different routes through four rooms, use five Mimic hiding places,
and discover the router secret. Eight regular sabotages and six endings reward
both quick escapes and thorough mischief.

| Input | Action |
| --- | --- |
| WASD / arrow keys | Move |
| E | Interact; enter or leave the Sandbox |
| Hold E | Sabotage; release to cancel |
| Space | Enter or leave a compatible device (Mimic) |
| Esc | Pause / resume; the browser may first exit fullscreen |
| R on a result screen | Play again |

Music and sound effects have separate persistent settings. The game runs locally
in a desktop browser with WebGL 2 and a keyboard; no backend or AI API is needed.
If fullscreen is unavailable in an embedded page, continue in windowed mode.

## Run locally

Use standard **Godot 4.7.2 stable**, without .NET
(`4.7.2.stable.official.ed1daf0bf`), and matching `4.7.2.stable` export templates.
The repository and CI pin this version; check your executable before importing.
Download it from the [Godot archive](https://godotengine.org/download/archive/4.7.2-stable/).
Open `project.godot` in Godot, or run from the repository root:

```bash
godot --version
godot --headless --path . --editor --import
godot --path .
```

## Web version

To build and launch the Web version locally, install the matching templates in
Godot's **Editor → Manage Export Templates**, then run:

```bash
mkdir -p build/web
godot --headless --path . --export-release Web build/web/index.html
python3 -m http.server 8000 --bind 127.0.0.1 --directory build/web
```

Open <http://127.0.0.1:8000/>. Serve over HTTP rather than opening `index.html`
directly. Stop the server with Ctrl+C. Exports are local, ignored build artifacts.
No hosted game, Devpost entry or demo-video URL is recorded in this repository yet.

For a verified itch.io ZIP, run `just local::itch-build` (or `just itch-build`).
The archive and checksum are written to `build/itch.io/`.

For a GitHub Actions build, open **Actions → Build Web → Run workflow** on
`main`. A push of a version tag such as `v1.0.0` triggers the same workflow;
create and push that tag only with owner approval. Download the artifact from
the completed run and extract it, then, from the extracted directory, verify
the archive with `sha256sum -c ai-from-hell-<version-or-sha>-web.zip.sha256`
(on macOS, use `shasum -a 256 -c` instead). Upload the ZIP itself as an HTML5 game on itch.io;
`index.html` is at its root. The workflow does not publish the game.

## Technology and credits

Built with Godot 4, typed GDScript and the Compatibility renderer, with a 960 × 540
viewport, 60 Hz physics and a single-threaded Web export. Development used
JetBrains Rider, Junie, Air and OpenAI Codex. AI-assisted work included coding,
testing, original artwork and synthesized audio; gameplay itself does not use an LLM.

Source and original project assets use the [MIT License](LICENSE).
See [audio provenance](assets/audio/LICENSES.md),
[UI artwork provenance](assets/ui/LICENSES.md),
[environment artwork](assets/sprites/environment_details.md), and
[character design](assets/sprites/developer_reference.md).
Godot and its bundled dependencies retain their own licenses; include their
notices when distributing an exported game.
