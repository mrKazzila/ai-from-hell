# Development and verification

Use the pinned Godot version and import/run/export commands in [README](../README.md).
CI in `.github/workflows/ci.yml` imports the project and runs the native test runner.
The separate `.github/workflows/build-web.yml` builds a Web ZIP on manual runs
and version tags. Its archive and checksum are retained for 14 days. The local
`just local::itch-build` command and CI use the same export and ZIP checks.
It does not replace a Web export or browser playtest.

The `just` recipes also require Godot 4.7.2 stable. If `godot` on PATH points to
another version, set `GODOT_BIN` to the pinned executable in a local `.env` file
(Git-ignored). For example, on macOS with a separate versioned installation:

```dotenv
GODOT_BIN="/Users/your-name/Applications/Godot-4.7.2.app/Contents/MacOS/Godot"
```

Then `just web` exports with that editor and serves the build. The same selection
applies to import, native run and test recipes. Install the matching 4.7.2 export
templates as described in README; a different editor version cannot use them.

## Automated tests

After importing the project, run the full native suite:

```bash
godot --headless --path . --script res://tests/runner.gd
```

The runner reports actual/expected values and exits nonzero on failure.

## Focused checks and previews

```bash
# Case-insensitive group-name filter; no matches exits nonzero
godot --headless --path . --script res://tests/runner.gd -- audio
# Menu, HUD and all result layouts at three resolutions
godot --headless --path . --script res://tests/ui_preview.gd
# Screenshots require a graphical session
godot --path . --script res://tests/ui_preview.gd -- --capture
# Re-bake only after intentionally changing static navigation geometry
godot --headless --path . --script res://tests/bake_navigation.gd
```

Tests use separate settings files and controlled counters. Inspect actual/expected
output and the final failure count. UI screenshots go to `build/ui_review/`.
The music generator and preview tools in `tools/` are reusable engineering sources;
they are not runtime dependencies. Keep test fixtures out of release exports.

## Browser smoke check

Serve the exported game using the README command. Confirm the menu appears,
open and close Help/Credits/Audio Settings, start a round, press E to escape,
move, pause/resume and restart after an outcome. Verify music begins after a
user gesture and independent audio settings persist on the same origin.
Test fullscreen and windowed fallback. Use [MVP scenarios](MVP.md) for complete
playthrough coverage; a successful export alone does not establish compatibility.
Record browser versions and unavailable checks explicitly. Firefox and mobile
were not covered by the historical release checks.

## Distribution and licenses

Keep `index.html` and its companion export files at the ZIP root. Include the
project [LICENSE](../LICENSE) and Godot's license/copyright/third-party notices
from the exact editor/templates used, including bundled font notices.
The project includes no separate font files; engine fonts and system fallbacks
retain their own licenses. Preserve [asset notices](../assets/ui/LICENSES.md).

The Web preset excludes tests, tools, reference images, documentation, builds
and the local maintainer archive. `.maintainer/` is Git-ignored and contains a
`.gdignore` marker; never include it in published source archives or release ZIPs.
Build a release from the public tracked tree, not an unrestricted ZIP of the
working directory. Do not publish without the owner's approval.
