[group('build')]
[doc('Import project assets with the pinned Godot editor')]
import-assets:
    godot --headless --path . --editor --import

[group('build')]
[doc('Export the release Web build to build/web')]
web-build:
    mkdir -p build/web
    godot --headless --path . --export-release Web build/web/index.html
