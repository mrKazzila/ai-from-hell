# Development and verification

Use the pinned Godot version and import/run/export commands in [README](../README.md).
CI in `.github/workflows/ci.yml` imports the project and runs the native test runner.
The separate `.github/workflows/build-web.yml` builds a Web ZIP on manual runs
and version tags. Its Actions artifact is retained for 14 days. A successful
version-tag build also prepares an unpublished GitHub Release draft with the
verified ZIP and SHA256 file. The local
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

`just test` and `just test-group GROUP` import assets and refresh Godot's global
script class cache before running tests. This also registers new classes after
switching branches or merging changes from another worktree.

After importing the project, run the full native suite:

```bash
godot --headless --path . --script res://tests/runner.gd
```

The runner reports actual/expected values and exits nonzero on failure.

## Focused checks and previews

```bash
# Case-insensitive group-name filter; no matches exits nonzero
godot --headless --path . --script res://tests/runner.gd -- audio
# Pending leaderboard result rollover, including persistence after reload
godot --headless --path . --script res://tests/hall_rollover_regression.gd
# Hall model and dialog/menu integration review
godot --headless --path . --script res://tests/hall_of_chaos_review.gd
# Menu, HUD and all result layouts at three resolutions
godot --headless --path . --script res://tests/ui_preview.gd
# Screenshots require a graphical session
godot --path . --script res://tests/ui_preview.gd -- --capture
# Re-bake only after intentionally changing static navigation geometry
godot --headless --path . --script res://tests/bake_navigation.gd
```

Tests use separate settings files and controlled counters. Hall rollover checks
inject Unix timestamps, so boundary and delayed-save behavior does not wait in
real time. Inspect actual/expected output and the final failure count. UI
screenshots go to `build/ui_review/`.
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

## GitHub Release drafts

After the owner selects a version, create and push its tag from the intended
public commit (replace `v1.2.3` with the actual version):

```bash
git tag v1.2.3 <commit-sha>
git push origin v1.2.3
```

Wait for the **Build Web** workflow's `web` and `release-draft` jobs to succeed.
The draft is created only for a `v*` tag. Manual runs from branches produce an
Actions artifact but no release. The draft title is `AI From Hell <version>`;
its notes are generated automatically. GitHub also supplies source code archives.
The `release-draft` job downloads the two files from the same run, checks the
archive's SHA256, and confirms that the remote tag points to the built commit.
The workflow summary links to the draft and reports the archive size.

Open the draft in GitHub Releases. Review the title, generated notes, ZIP,
checksum file, licenses, and browser behavior before publication. Download the
two attached assets and verify them locally with `sha256sum --check` from the
directory containing both files. The attached ZIP is the Web export, not the
Actions artifact wrapper. The owner can publish with the GitHub **Publish
release** button or with:

```bash
gh release edit v1.2.3 --repo mrKazzila/ai-from-hell --draft=false
```

For a transient build failure, use **Re-run jobs** in the original workflow run.
The draft job reuses an existing draft without changing
its title or notes. It checks existing asset names and bytes, uploads only
missing assets, and fails if an asset conflicts or the release is already
published. If the build requires a source fix, make the fix on a new commit and
use a new version tag. If an asset conflicts, review the conflict rather than
replacing the release asset automatically. Keep existing tags at their original
commits.

## Booth storage

Hall of Chaos records and counters share `user://leaderboard.json` (schema 1). In Web builds, Godot stores `user://` in browser storage for the current origin and profile. Availability depends on browser permissions, embedding, private mode, quota and storage retention. Records may disappear after site data is cleared and do not transfer between origins, devices or browsers. Failed writes leave the active session playable with its in-memory data.

For a new event, close other game tabs or instances, open Hall of Chaos and press Ctrl+Shift+Backspace. Confirm **Reset Booth Data** to clear the local scores and counters. The confirmation defaults to Cancel. The reset targets the Hall file and its temporary file. Audio preferences keep their separate storage.
