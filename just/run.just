[group('local')]
[doc('Run the game locally in Godot')]
run: check-godot
    {{quote(godot_bin)}} --path .

[group('local')]
[doc('Export and serve the Web game at http://127.0.0.1:8000/')]
web: web-build
    python3 -m http.server 8000 --bind 127.0.0.1 --directory build/web

[group('local')]
[doc('Serve an existing Web export at http://127.0.0.1:8000/')]
web-serve:
    python3 -m http.server 8000 --bind 127.0.0.1 --directory build/web
