# AI from Hell audio assets

[Original in Russian](LICENSES.ru.md)

All listed assets are original and were created for this project by Codex from mathematical synthesis between 2026-12-02 and 2026-12-04. The project used no external recordings, samples, compositions, voices, or libraries. The project [MIT License](../../LICENSE) covers these assets. No separate third-party attribution is required.

| Asset | Source / reproducible source files | Usage | License |
| --- | --- | --- | --- |
| `quiet_intrusion.wav` — Quiet Intrusion | `tools/generate_music.py`, `python3 tools/generate_music.py` | Original 24-second stealth synth loop with bass, arpeggios, minor chords, and muted rhythm | MIT |
| Eight required SFX | `game/audio/tone_generator.gd`, sequences in `game/audio/audio_controller.gd` | Interaction, sabotage success, detection, Mimic entry/exit, Berserk, win, loss | MIT |
| Sandbox and Mimic warnings | `game/audio/tone_generator.gd`, frequencies in `sandbox.gd` / `device.gd` | Existing synthesized warning sounds, now routed through the SFX bus | MIT |
| POL-D: Puzzled / Grumble (2026-12-04) | `ToneGenerator.create_phrase()`, `[240, 320]` and `[155, 120]` Hz sequences in `audio_controller.gd` | Two 0.32 s NPC reactions for losing the trail and reacting to a noticed malfunction or sabotage. A separate −14 dB SFX voice yields to required cues | MIT |

Music uses mono 16-bit PCM at 22050 Hz and 160 BPM with a half-time pulse. It imports with Forward loop enabled. SFX are synthesized in memory without runtime dependencies. The repository includes the sources. The Python generator is unnecessary at runtime and excluded from the Web PCK.

Router secret (2026-12-03). Original one-second dial-up sound from mathematical synthesis in `ToneGenerator.create_dial_up()`, using a frequency sweep, alternating tones, and phase modulation. No YouTube material, external recordings, or samples were used. The project MIT license applies. The cue does not generate in-game noise for the NPC.
