"""Original AI from Hell soundtrack: deterministic 16-bar stealth synth loop (MIT)."""
import math
from pathlib import Path
import struct
import wave

RATE = 22050
BEAT = 0.375  # 160 BPM, half-time stealth pulse
BARS = 16
SAMPLES = round(RATE * BEAT * 4 * BARS)
ROOTS = (45, 41, 48, 43)
MELODY = (0, 7, 12, 3, 10, 7, 3, 7)


def frequency(note):
    return 440 * 2 ** ((note - 69) / 12)


def render():
    data = bytearray()
    for i in range(SAMPLES):
        t = i / RATE
        beat = int(t / BEAT)
        bar = beat // 4
        root = ROOTS[(bar // 4) % 4]
        phase = (t % BEAT) / BEAT
        bass = math.sin(math.tau * frequency(root) * t) * (1 - phase) ** 2 * 0.19
        step = int(t / (BEAT / 2))
        arp_phase = (t % (BEAT / 2)) / (BEAT / 2)
        arp = math.sin(math.tau * frequency(root + 24 + MELODY[step % 8]) * t)
        arp *= math.sin(math.pi * arp_phase) ** 2 * 0.065
        pad = sum(math.sin(math.tau * frequency(root + n) * t) for n in (12, 15, 19))
        pad *= 0.025 * math.sin(math.pi * (t % (BEAT * 16)) / (BEAT * 16)) ** 2
        kick = math.sin(math.tau * (55 * phase * BEAT + 3 * (1 - math.exp(-phase * 20))))
        kick *= math.exp(-phase * 20) * (0.12 if beat % 2 == 0 else 0)
        edge = min(1.0, t / 0.02, (SAMPLES / RATE - t) / 0.02)
        data.extend(struct.pack('<h', round((bass + arp + pad + kick) * edge * 32767)))
    target = Path(__file__).resolve().parents[1] / 'assets/audio/quiet_intrusion.wav'
    with wave.open(str(target), 'wb') as output:
        output.setparams((1, 2, RATE, 0, 'NONE', 'not compressed'))
        output.writeframes(data)


if __name__ == '__main__':
    render()
