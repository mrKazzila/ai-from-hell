# M5-06 — Release checklist

[Original in Russian](RELEASE_CHECKLIST.ru.md)

**REVIEW · 2026-12-08 · based on `8fbe706` with an export filter change.** The package is ready for the project owner's acceptance review.

## itch.io package

- [x] `build/m5-06/ai-from-hell-web.zip` — 11,801,446 bytes, 11 files, 41,677,761 bytes unpacked.
- [x] SHA-256 `056f5bb5a03e5af4e21d0ae92aa92dfde05cc0c6519c27beabf72f15c2931198`. ZIP CRC checks and comparison with the unpacked export passed.
- [x] Root-level `index.html`, JavaScript and audio worklets, WASM, PCK, splash screen, and icons. Paths in the HTML match archive filenames exactly, including case. The package excludes internal QA materials and source scripts. The PCK contains compiled game resources.
- [x] Verified the size and MD5 of all 239 PCK entries. Comparison with M5-05 confirmed the removal of three test fixtures and two reference images along with their imports. Shared game resources have the same checksums. The internal class and UID caches changed. The WASM matches byte for byte.
- [x] The package includes the project MIT license and notices for Godot and its dependencies. The [itch.io page draft](ITCH_IO_RELEASE.md) documents the content and rights. The cover, key art, and two gallery screenshots are ready in `build/m5-06/media/`.
- [x] The project owner accepted WEB-01 as a known limitation in M5-05. Standalone play was checked again with the current package.
- [ ] Project owner acceptance and a preview check on the actual itch.io page. Upload and publication await the owner's approval.

To serve the unpacked archive from the project root:

```bash
mkdir -p build/m5-06/unpacked
unzip -o build/m5-06/ai-from-hell-web.zip -d build/m5-06/unpacked
python3 -m http.server 8046 --bind 127.0.0.1 --directory build/m5-06/unpacked
```

Open <http://127.0.0.1:8046/index.html>. To export again, install Godot 4.7.2 and its export templates, create an empty output folder, and run `godot --headless --path . --export-release Web <folder>/index.html`. Add the project license and engine notices as in the verified ZIP. The file manifest and checksums are saved in `build/m5-06/logs/`.

## Automated checks

| Check | Result |
| --- | --- |
| Godot 4.7.2 import | PASS. Local warnings about the case of the Godot settings directory. |
| Full runner | PASS, 116 groups, 3,003 checks, 0 failures. The negative test expects a read error for a corrupted ConfigFile. |
| Wins and losses | PASS in the runner. AI WINS, SECRET WIN, PERFECT WIN, AGENT CAPTURED, EMERGENCY CONTAINMENT, and SESSION EXPIRED. Checked outcome conditions, priority, statistics, and transitions from the result screen. One older group still mentions five outcomes in its name and includes a check for Secret Win. |
| UI check | PASS for layout. 36 previews, including all six results at each of 960 × 540, 1280 × 720, and 1920 × 1080. The headless preview emitted ObjectDB and retained-resource warnings on exit, as seen in the previous preview. |
| Developer Ambient Activities | PASS in the runner. Coffee, TV/Music, and Thinking, including availability, navigation, cancellation, and perception priority. |
| Thought Bubbles | PASS in the runner. Context, repetition, readable bounds, and suppression during danger. |
| Release export and archive | PASS. Export exit code 0. Single-threaded Compatibility, standard HTML shell, PWA off. Checked the PCK, ZIP, and loading the unpacked build. |

The logs `import.log`, `runner.log`, `ui.log`, `export.log`, and `package.log`, along with the PCK manifest, are in `build/m5-06/logs/`. Automated checks on this revision confirm wins, losses, and activities. See [M5-05](../qa/M5_05_BROWSER_REGRESSION.md) for end-to-end results and activity screenshots from the previous milestone.

## Browser smoke tests on the unpacked ZIP

| Browser | Observation |
| --- | --- |
| Chrome 159, macOS | Menu, How to Play, Credits, starting a round, Audio Settings panel, entering Fullscreen and exiting with Esc, Pause/Resume, movement after exiting, and returning to Main Menu. The map and HUD are visible. |
| Safari 27.2, macOS | Menu, starting a round, entering Fullscreen, and exiting with Esc. |
| Firefox | NOT TESTED. Firefox was absent from the installed browsers. |

The keys shown in How to Play match InputMap. A static search found no debug output calls in `game/` or external navigation from the menu. Root-level dependencies were verified against their exact filenames. This ZIP did not receive another complete browser playthrough covering all six outcomes or a visual check of each ambient activity.

**Chrome console.** The engine confirmed WebGL 2 Compatibility. The console showed `INVALID_OPERATION` warnings for `bindBuffer` and `bufferSubData`. The short smoke test showed no visible rendering failures or game lockups. The cause and impact over a longer round remain unknown. The log is at `build/m5-06/logs/chrome-console.txt`. All requested game files returned HTTP 200. The only 404 in the HTTP log came from the internal path `/.well-known/appspecific/com.chrome.devtools.json` after opening DevTools. The Safari console was not checked separately.

## Before publishing

- [ ] Listen to music and SFX in both browsers, including after a user gesture and through Pause, Resume, and Fullscreen. Check that Music/SFX settings persist after reload.
- [ ] Play an active round through Chase and Final Hunt on a hardware GPU. Record the browser, device, resolution, FPS, and any visual glitches. Check whether the WebGL warnings recur and affect rendering.
- [ ] If Firefox with WebGL 2 is available, load the game and check input, pause, fullscreen, and restart.
- [ ] After owner approval, check the itch.io iframe, focus after Click to Play, audio, fullscreen, a full round, and starting again. This step closes AC-11.3.
- [ ] If WEB-01 recurs, capture the browser's denial message and the iframe permissions. The original denial could not be reproduced and its cause remains unknown. Continuing in windowed mode is the working fallback.

## Changed files

- `export_presets.cfg` excludes tests, tools, builds, and the reference asset segment from the Web PCK.
- `docs/release/ITCH_IO_RELEASE.md` covers page copy, configuration, media, credits, and licenses.
- `docs/release/RELEASE_CHECKLIST.md` is this report.
- `docs/DEVLOG.md` and `docs/ROADMAP.md` record release preparation and M5-05/M5-06 statuses.
