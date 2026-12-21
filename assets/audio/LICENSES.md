# AI from Hell audio assets

[Original in Russian](LICENSES.ru.md)

The original loop and SFX were created for this project by Codex from mathematical synthesis between 2026-12-02 and 2026-12-04. Junie synthesized the complementary music layers on 2026-12-21. No external recordings, samples, compositions, or voices were used. The project [MIT License](../../LICENSE) covers these assets.

| Asset | Source / reproducible source files | Usage | License |
| --- | --- | --- | --- |
| `quiet_intrusion.wav` — Quiet Intrusion | `tools/generate_music.py`, `python3 tools/generate_music.py` | Original 24-second stealth synth loop with bass, arpeggios, minor chords, and muted rhythm | MIT |
| `quiet_suspicion.ogg`, `quiet_panic.ogg` | `python3 -B tools/generate_dynamic_music.py` (NumPy; FFmpeg with `libvorbis`, or `VORBIS_ENCODER=vorbis` for FFmpeg's built-in encoder) | Synchronized mono Vorbis layers: offbeat plucks and a sustained fifth; bowed eighth notes and brushed backbeat. Add `--preview-only` to render the five Ogg mixes in `build/audio-review/` without rewriting runtime audio. | MIT |
| `quiet_capture_accent.ogg`, `quiet_escort.ogg` | `python3 -B tools/generate_dynamic_music.py` (same offline dependencies) | A descending A-minor motif accent and a 24-second, 80 BPM escort loop reusing the original bass roots and arpeggio intervals. The loop is mixed only during Developer capture return. | MIT |
| `quiet_victory.ogg`, `quiet_defeat.ogg` | `python3 -B tools/generate_dynamic_music.py --result-only` (NumPy; FFmpeg with Vorbis encoding) | Matching 24-second result loops: victory develops the original four-note major motif over the Quiet Intrusion chord sequence; defeat slows and lowers the existing A–F–C–C loss motif. Each loop starts after its existing WIN/LOSS one-shot cue. | MIT |
| Eight required SFX | `game/audio/tone_generator.gd`, sequences in `game/audio/audio_controller.gd` | Interaction, sabotage success, detection, Mimic entry/exit, Berserk, win, loss | MIT |
| Sandbox and Mimic warnings | `game/audio/tone_generator.gd`, frequencies in `sandbox.gd` / `device.gd` | Existing synthesized warning sounds, now routed through the SFX bus | MIT |
| POL-D: Puzzled / Grumble (2026-12-04) | `ToneGenerator.create_phrase()`, `[240, 320]` and `[155, 120]` Hz sequences in `audio_controller.gd` | Two 0.32 s NPC reactions for losing the trail and reacting to a noticed malfunction or sabotage. A separate −14 dB SFX voice yields to required cues | MIT |

The base uses mono 16-bit PCM at 22050 Hz and 160 BPM with a half-time pulse. The gameplay streams, escort loop, and result loops are configured to loop forward from zero; the capture accent is a one-shot. `--preview-only` renders five review Ogg files without rewriting runtime audio; `05_capture_demo.ogg` uses Opus and the other four use Vorbis. SFX are synthesized in memory without runtime dependencies. The repository includes the sources. The Python generators are unnecessary at runtime and excluded from the Web PCK.

Router secret (2026-12-03). Original one-second dial-up sound from mathematical synthesis in `ToneGenerator.create_dial_up()`, using a frequency sweep, alternating tones, and phase modulation. No YouTube material, external recordings, or samples were used. The project MIT license applies. The cue does not generate in-game noise for the NPC.
