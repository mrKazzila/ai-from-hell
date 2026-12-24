[private]
check-godot:
    #!/usr/bin/env sh
    set -eu
    version="$({{quote(godot_bin)}} --version)"
    case "$version" in
        4.7.2.stable.*) ;;
        *) printf '%s\n' "Expected Godot 4.7.2 stable; found $version. Set GODOT_BIN in .env to the pinned executable." >&2; exit 1 ;;
    esac

[group('build')]
[doc('Import project assets with the pinned Godot editor')]
import-assets: check-godot
    @{{quote(godot_bin)}} --headless --path . --editor --import

[group('build')]
[doc('Export the release Web build to build/web')]
web-build: check-godot
    mkdir -p build/web
    {{quote(godot_bin)}} --headless --path . --export-release Web build/web/index.html
