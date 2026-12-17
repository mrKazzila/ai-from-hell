# Shared local and CI Web export and packaging.
set working-directory := "."

itch-export:
    #!/usr/bin/env python3
    import hashlib, json, os, pathlib, shutil, subprocess, sys
    root = pathlib.Path.cwd()
    binary = os.environ.get("GODOT_BIN", "godot")
    version = subprocess.check_output([binary, "--version"], text=True).strip()
    if not version.startswith("4.7.2.stable."):
        sys.exit("Expected Godot 4.7.2 stable; set GODOT_BIN to the pinned executable. Found: " + version)
    base = pathlib.Path.home() / "Library/Application Support/Godot" if sys.platform == "darwin" else pathlib.Path(os.environ.get("XDG_DATA_HOME", str(pathlib.Path.home() / ".local/share"))) / "godot"
    templates = base / "export_templates/4.7.2.stable"
    if not (templates / "web_nothreads_release.zip").is_file():
        sys.exit("Missing matching web_nothreads_release.zip export template: " + str(templates))
    output = root / "build/itch.io"
    if (root / "build").is_symlink() or output.is_symlink():
        sys.exit("Refusing symlink output directory")
    if output.exists():
        shutil.rmtree(output)
    (output / "web").mkdir(parents=True)
    subprocess.run([binary, "--headless", "--path", str(root), "--export-release", "Web", str(output / "web/index.html")], check=True)
    manifest = {p.relative_to(output / "web").as_posix(): hashlib.sha256(p.read_bytes()).hexdigest() for p in (output / "web").rglob("*") if p.is_file()}
    (output / "manifest.json").write_text(json.dumps(manifest, sort_keys=True))

itch-package:
    #!/usr/bin/env python3
    import hashlib, json, pathlib, zipfile
    root = pathlib.Path("build/itch.io")
    web = root / "web"
    assert (web / "index.html").is_file(), "Export first"
    files = sorted(web.rglob("*"))
    assert not any(p.is_symlink() for p in files), "Symlinks are not runtime files"
    actual = {p.relative_to(web).as_posix(): hashlib.sha256(p.read_bytes()).hexdigest() for p in files if p.is_file()}
    assert actual == json.loads((root / "manifest.json").read_text()), "Export changed; run itch-export again"
    with zipfile.ZipFile(root / "ai-from-hell-web.zip", "w", zipfile.ZIP_DEFLATED, compresslevel=9) as archive:
        for path in files:
            if path.is_file():
                info = zipfile.ZipInfo(path.relative_to(web).as_posix(), (1980, 1, 1, 0, 0, 0))
                info.compress_type = zipfile.ZIP_DEFLATED
                info.external_attr = 0o100644 << 16
                archive.writestr(info, path.read_bytes())

itch-verify:
    #!/usr/bin/env python3
    import hashlib, pathlib, stat, zipfile
    path = pathlib.Path("build/itch.io/ai-from-hell-web.zip")
    with zipfile.ZipFile(path) as archive:
        entries = archive.infolist()
        names = [entry.filename for entry in entries]
        assert len(names) == len(set(names)), "Duplicate names"
        assert {"index.html", "index.js", "index.wasm", "index.pck"} <= set(names), "Missing root runtime files"
        assert len(entries) <= 1000, "Too many files"
        total = sum(entry.file_size for entry in entries)
        assert total <= 500_000_000, "Unpacked size exceeds 500 MB"
        forbidden = {".git", ".idea", ".maintainer", ".godot", "tests", "docs", "__MACOSX", "chrome-profile"}
        for entry in entries:
            name = entry.filename
            parts = name.split("/")
            assert not name.startswith("/") and not any(p in ("", ".", "..") for p in parts), "Unsafe path"
            assert "\\" not in name and ":" not in name and not any(ord(c) < 32 for c in name), "Unsafe filename"
            assert len(name) <= 240 and entry.file_size <= 200_000_000, "File limit exceeded"
            assert name.isascii() or entry.flag_bits & 0x800, "Filename must be UTF-8"
            assert not stat.S_ISLNK(entry.external_attr >> 16), "Symlink"
            assert not forbidden.intersection(parts), "Private artifacts"
            assert not name.endswith((".gd", ".log", ".tmp", ".map", ".pyc")) and ".DS_Store" not in parts, "Source/debug/cache artifact"
        assert archive.testzip() is None, "CRC failure"
    digest = hashlib.sha256(path.read_bytes()).hexdigest()
    path.with_suffix(".zip.sha256").write_text(digest + "  " + path.name + "\n")
    print(f"Archive: {path}\nZIP bytes: {path.stat().st_size}\nUnpacked bytes: {total}\nFiles: {len(entries)}\nSHA-256: {digest}\nVerification: PASS")
    print("Devpost 35 MB attachment: " + ("fits" if path.stat().st_size <= 35_000_000 else "too large (itch.io build remains valid)"))

itch-build: itch-export itch-package itch-verify
    @echo 'Ready: build/itch.io/ai-from-hell-web.zip'

itch-serve host="127.0.0.1" port="8000":
    @echo 'Open http://{{host}}:{{port}}/'
    python3 -m http.server {{quote(port)}} --bind {{quote(host)}} --directory build/itch.io/web

itch-clean:
    #!/usr/bin/env python3
    import pathlib, shutil
    path = pathlib.Path("build/itch.io")
    assert not path.parent.is_symlink() and not path.is_symlink(), "Refusing symlink output directory"
    if path.exists():
        shutil.rmtree(path)
