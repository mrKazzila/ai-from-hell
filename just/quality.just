[group('quality')]
[doc('Run the native Godot test suite')]
test: import-assets
    @{{quote(godot_bin)}} --headless --path . --script res://tests/runner.gd

[group('quality')]
[doc('Run one native test group, for example: just test-group audio')]
[positional-arguments]
test-group GROUP: import-assets
    {{quote(godot_bin)}} --headless --path . --script res://tests/runner.gd -- "$1"

[group('quality')]
[doc('Lint GDScript in game/ and tests/ with GDToolkit')]
lint:
    gdlint game tests

[group('quality')]
[doc('Check GDScript formatting without changing files')]
format-check:
    gdformat --check game tests

[group('quality')]
[doc('Format GDScript in game/ and tests/ with GDToolkit')]
format:
    gdformat game tests
