# Just recipes

This directory groups project commands by purpose: `build.just` imports and
exports the game, `run.just` launches the Godot and Web versions, and
`quality.just` runs tests, GDScript linting and formatting. `main.just` imports
the groups; the root `justfile` exposes them. Run `just` to see the command list.
The optional, Git-ignored `local.just` is for machine-specific recipes.

Use the pinned Godot version and matching Web export templates from the root
[README](../README.md). The lint and format recipes require `gdlint` and
`gdformat` from GDToolkit on `PATH`. `just web` exports and serves the game;
`just web-serve` serves an existing export. Stop the local server with Ctrl+C.
