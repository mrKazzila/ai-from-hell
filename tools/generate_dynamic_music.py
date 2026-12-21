"""Render original Quiet Intrusion layers and Ogg review mixes (offline: NumPy, FFmpeg)."""
import argparse
import os
from pathlib import Path
import subprocess

import numpy as np

from generate_music import BEAT, MELODY, RATE, ROOTS, SAMPLES


ROOT = Path(__file__).resolve().parents[1]
AUDIO = ROOT / 'assets/audio'
REVIEW = ROOT / 'build/audio-review'
FFMPEG = os.environ.get('FFMPEG', 'ffmpeg')
VORBIS_ENCODER = os.environ.get('VORBIS_ENCODER', 'libvorbis')
VORBIS_QUALITY = os.environ.get('VORBIS_QUALITY', '5')
CAPTURE_PREVIEW_ENCODER = os.environ.get('CAPTURE_PREVIEW_ENCODER', 'libopus')
GAINS = ((1, 0, 0), (0.90, 1, 0), (0.80, 0.88, 1))
CAPTURE_SECONDS = 0.45
CAPTURE_END_SECONDS = 0.35
CAPTURE_ACCENT_GAIN = 10 ** (-5 / 20)
RESULT_GAIN = 1.65


def hz(note):
    return 440 * 2 ** ((note - 69) / 12)


def shape(age, attack, decay):
    return np.minimum(age / attack, 1) ** 2 * np.exp(-age / decay)


def compose():
    t = np.arange(SAMPLES) / RATE
    beat = t / BEAT
    root = np.take(ROOTS, beat.astype(int) // 16)
    edge = np.minimum(1, np.minimum(t, SAMPLES / RATE - t) / 0.012)

    # Answer the existing arpeggio in the spaces between bass attacks.
    swung = beat - 0.5
    age = (swung % 1) * BEAT
    motif = np.floor(swung).astype(int) % 8
    pitch = hz(root + np.take((19, 15, 12, 19, 15, 22, 19, 15), motif))
    phase = 2 * np.pi * pitch * age
    pluck = np.sin(phase + 0.65 * np.exp(-age * 14) * np.sin(2 * phase))
    pluck *= shape(age, 0.012, 0.096) * np.take((1, .4, .78, .55, 1, .5, .72, .34), motif)
    shadow = np.sin(2 * np.pi * hz(root + 7) * ((beat % 16) * BEAT))
    shadow *= np.sin(np.pi * (beat % 16) / 16) ** 2
    suspicion = edge * (0.132 * pluck + 0.045 * shadow)

    # Short bowed ostinato, with a brushed backbeat rather than an alarm tone.
    half = np.floor(beat * 2).astype(int)
    age = ((beat * 2) % 1) * BEAT / 2
    phase = 2 * np.pi * hz(root + np.take((12, 7, 12, 15, 12, 7, 19, 7), half % 8)) * age
    bow = np.sin(phase) + 0.33 * np.sin(2 * phase) + 0.15 * np.sin(3 * phase)
    bow *= shape(age, 0.008, 0.060) * np.take((1, .56, .72, .5), half % 4)
    rng = np.random.default_rng(160)
    noise = rng.uniform(-1, 1, SAMPLES)
    brush = (noise - np.roll(noise, 1)) * shape(age, 0.003, 0.021)
    panic = edge * (0.172 * bow + np.where(half % 8 == 4, 0.12, 0.032) * brush)
    return suspicion, panic


def compose_capture_accent():
    note_seconds = 0.16
    frames_per_note = round(RATE * note_seconds)
    t = np.arange(frames_per_note * 3) / RATE
    note = np.minimum((t / note_seconds).astype(int), 2)
    age = t - note * note_seconds
    notes = np.take((12, 7, 0), note)
    root = np.take(ROOTS, np.zeros(len(t), dtype=int))
    pitch = hz(root + notes)
    phase = 2 * np.pi * pitch * age
    attack = np.minimum(age / 0.012, 1)
    release = np.minimum((note_seconds - age) / 0.024, 1)
    envelope = np.minimum(attack, release)
    return 0.16 * envelope * (np.sin(phase) + 0.12 * np.sin(2 * phase))


def compose_escort():
    t = np.arange(SAMPLES) / RATE
    beat_seconds = BEAT * 2
    beat = t / beat_seconds
    beat_index = np.floor(beat).astype(int)
    note_age = (beat % 1) * beat_seconds
    root_index = np.minimum(beat_index // 8, len(ROOTS) - 1)
    root = np.take(ROOTS, root_index)
    motif = np.take(MELODY, beat_index % len(MELODY))
    pitch = hz(root + motif)
    phase = 2 * np.pi * pitch * note_age
    envelope = np.minimum(note_age / 0.018, 1) ** 2 * np.exp(-note_age / 0.28)
    edge = np.minimum(1, np.minimum(t, SAMPLES / RATE - t) / 0.012)
    return edge * 0.20 * envelope * (np.sin(phase) + 0.10 * np.sin(2 * phase))


def compose_victory():
    t = np.arange(SAMPLES) / RATE
    bar = np.floor(t / (BEAT * 4)).astype(int)
    chord = (bar // 4) % len(ROOTS)
    root = np.take(ROOTS, chord)
    phrase_step = np.floor((t % (BEAT * 8)) / (BEAT * 2)).astype(int)
    chord_notes = np.array(((27, 31, 34, 39), (28, 31, 35, 40), (28, 31, 35, 40), (28, 31, 35, 40)))
    note = chord_notes[chord, phrase_step]
    note_age = t % (BEAT * 2)
    melody_phase = 2 * np.pi * hz(root + note) * note_age
    melody = np.sin(melody_phase) + 0.12 * np.sin(2 * melody_phase)
    melody *= shape(note_age, 0.018, 0.31)

    pulse_age = (t % (BEAT * 2))
    bass_phase = 2 * np.pi * hz(root - 12) * pulse_age
    bass = np.sin(bass_phase) * shape(pulse_age, 0.012, 0.34)
    chord_quality = np.array((15, 16, 16, 16))[chord]
    pad = np.sin(2 * np.pi * hz(root + 12) * t)
    pad += 0.7 * np.sin(2 * np.pi * hz(root + chord_quality) * t)
    pad += 0.5 * np.sin(2 * np.pi * hz(root + 19) * t)
    pad *= np.sin(np.pi * (t % (BEAT * 16)) / (BEAT * 16)) ** 2
    edge = np.minimum(1, np.minimum(t, SAMPLES / RATE - t) / 0.012)
    return edge * RESULT_GAIN * (0.105 * melody + 0.055 * bass + 0.018 * pad)


def compose_defeat():
    t = np.arange(SAMPLES) / RATE
    beat_seconds = BEAT * 2
    beat = t / beat_seconds
    beat_index = np.floor(beat).astype(int)
    root = np.take(ROOTS, np.minimum(beat_index // 8, len(ROOTS) - 1))
    note_age = (beat % 1) * beat_seconds
    motif = np.take((57, 53, 48, 36), beat_index % 4)
    melody_phase = 2 * np.pi * hz(motif) * note_age
    melody = np.sin(melody_phase) + 0.12 * np.sin(2 * melody_phase)
    melody *= shape(note_age, 0.025, 0.40)

    bass_phase = 2 * np.pi * hz(root - 12) * note_age
    bass = np.sin(bass_phase) * shape(note_age, 0.015, 0.28)
    chord_index = np.minimum(beat_index // 8, len(ROOTS) - 1)
    chord_quality = np.take((15, 16, 16, 16), chord_index)
    pad = np.sin(2 * np.pi * hz(root + 12) * t)
    pad += 0.6 * np.sin(2 * np.pi * hz(root + chord_quality) * t)
    pad += 0.4 * np.sin(2 * np.pi * hz(root + 19) * t)
    pad *= np.sin(np.pi * (t % (BEAT * 16)) / (BEAT * 16)) ** 2
    edge = np.minimum(1, np.minimum(t, SAMPLES / RATE - t) / 0.012)
    return edge * RESULT_GAIN * (0.115 * melody + 0.045 * bass + 0.016 * pad)


def encode(path, samples, codec=None):
    codec = codec or VORBIS_ENCODER
    command = [FFMPEG, '-v', 'error', '-y', '-f', 'f32le', '-ar', str(RATE), '-ac', '1', '-i', 'pipe:0',
               '-fflags', '+bitexact']
    if codec == 'libopus':
        command.extend(['-c:a', codec, '-b:a', '128k', '-application', 'audio', '-ac', '2'])
    else:
        command.extend(['-c:a', codec, '-strict', '-2', '-q:a', VORBIS_QUALITY])
    if codec == 'vorbis':
        command.extend(['-ac', '2'])
    command.append(str(path))
    subprocess.run(command, input=samples.astype('<f4').tobytes(), check=True)


def decode(path, expected_samples=SAMPLES):
    raw = subprocess.check_output([FFMPEG, '-v', 'error', '-i', str(path), '-t', str(expected_samples / RATE),
                                  '-f', 'f32le', '-ac', '1', '-ar', str(RATE), '-'])
    signal = np.frombuffer(raw, dtype='<f4')
    if len(signal) != expected_samples:
        raise ValueError(f'{path}: {len(signal)} decoded samples; expected {expected_samples}')
    return signal


def preview(name, samples, codec=None):
    if not np.all(np.isfinite(samples)):
        raise ValueError(f'{name}: mix contains non-finite samples')
    if np.max(np.abs(samples)) >= 1:
        raise ValueError(f'{name}: mix would clip')
    encode(REVIEW / f'{name}.ogg', samples, codec)


def transition(t, start, duration):
    x = np.clip((t - start) / duration, 0, 1)
    return x * x * (3 - 2 * x)


def loss_cue():
    note_seconds = 0.16
    frames_per_note = round(RATE * note_seconds)
    t = np.arange(frames_per_note) / RATE
    envelope = 1 - np.arange(frames_per_note) / frames_per_note
    notes = []
    for pitch in (440.0, 349.23, 261.63, 130.81):
        notes.append(0.18 * np.sin(2 * np.pi * pitch * t) * envelope)
    return np.concatenate(notes)


def compose_capture_demo(layers, accent, escort):
    cue = loss_cue()
    duration = 35.0 + len(cue) / RATE
    frames = np.arange(round(duration * RATE))
    t = frames / RATE
    gains = np.array(GAINS[0], dtype=float)[:, None]
    for start, ramp, target in ((5, .85, GAINS[2]), (10, CAPTURE_SECONDS, (0, 0, 0))):
        gains = gains + (np.array(target)[:, None] - gains) * transition(t, start, ramp)
    escort_gain = transition(t, 10, CAPTURE_SECONDS) * (1 - transition(t, 35, CAPTURE_END_SECONDS))
    capture_mix = np.sum(gains * layers[:, frames % SAMPLES], axis=0)
    capture_mix += escort_gain * escort[frames % SAMPLES]
    accent_start = round(10 * RATE)
    accent_end = min(len(capture_mix), accent_start + len(accent))
    capture_mix[accent_start:accent_end] += CAPTURE_ACCENT_GAIN * accent[:accent_end - accent_start]
    cue_start = round(35 * RATE)
    cue_end = min(len(capture_mix), cue_start + len(cue))
    capture_mix[cue_start:cue_end] += cue[:cue_end - cue_start]
    return capture_mix


def render(preview_only=False, capture_only=False, result_only=False):
    REVIEW.mkdir(parents=True, exist_ok=True)
    stems = [AUDIO / f'quiet_{name}.ogg' for name in ('suspicion', 'panic')]
    capture_assets = [AUDIO / 'quiet_capture_accent.ogg', AUDIO / 'quiet_escort.ogg']
    result_assets = [AUDIO / 'quiet_victory.ogg', AUDIO / 'quiet_defeat.ogg']
    if not preview_only:
        if not capture_only and not result_only:
            for path, samples in zip(stems, compose()):
                encode(path, samples)
        if not result_only:
            for path, samples in zip(capture_assets, (compose_capture_accent(), compose_escort())):
                encode(path, samples)
        if not capture_only:
            for path, samples in zip(result_assets, (compose_victory(), compose_defeat())):
                encode(path, samples)
    if capture_only or result_only:
        return
    sources = [AUDIO / 'quiet_intrusion.wav', *stems]
    layers = np.array([decode(path) for path in sources])
    for name, gains in zip(('01_mischief', '02_suspicion', '03_panic'), GAINS):
        preview(name, np.dot(gains, layers))

    frames = np.arange(60 * RATE)
    t = frames / RATE
    gains = np.array(GAINS[0], dtype=float)[:, None]
    for start, duration, target in ((15, 2, GAINS[1]), (35, .85, GAINS[2]), (59.2, .8, (0, 0, 0))):
        gains = gains + (np.array(target)[:, None] - gains) * transition(t, start, duration)
    preview('04_full_transition_demo', np.sum(gains * layers[:, frames % SAMPLES], axis=0))

    accent = decode(capture_assets[0], round(RATE * 0.16) * 3)
    escort = decode(capture_assets[1])
    preview('05_capture_demo', compose_capture_demo(layers, accent, escort), CAPTURE_PREVIEW_ENCODER)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--preview-only', action='store_true', help='Read existing stems without regenerating them.')
    parser.add_argument('--capture-only', action='store_true', help='Generate only the capture cue and escort loop.')
    parser.add_argument('--result-only', action='store_true', help='Generate only the victory and defeat loops.')
    arguments = parser.parse_args()
    render(arguments.preview_only, arguments.capture_only, arguments.result_only)