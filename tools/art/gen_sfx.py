"""Tiny 8-bit style sound effects, generated procedurally.

Run: python tools/art/gen_sfx.py
Writes 22050 Hz mono 16-bit WAV files to assets/sfx/.
"""
from __future__ import annotations

import math
import os
import struct
import wave

RATE = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sfx")


def tone(freq, seconds, volume=0.22, shape="square", decay=True):
    n = max(1, int(RATE * seconds))
    out = []
    for i in range(n):
        t = i / RATE
        phase = (t * freq) % 1.0
        if shape == "square":
            v = 1.0 if phase < 0.5 else -1.0
        elif shape == "saw":
            v = 2.0 * phase - 1.0
        else:
            v = math.sin(phase * 2.0 * math.pi)
        env = 1.0
        if decay:
            env = max(0.0, 1.0 - (i / n) ** 1.4)
        # 2 ms attack to avoid clicks
        attack = min(1.0, i / (RATE * 0.002))
        out.append(v * volume * env * attack)
    return out


def concat(*parts):
    samples = []
    for p in parts:
        samples.extend(p)
    return samples


def save(name, samples):
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        frames = b"".join(struct.pack("<h", int(max(-1.0, min(1.0, s)) * 32767)) for s in samples)
        w.writeframes(frames)
    print("wrote", path)


def build():
    save("click", tone(760, 0.045, 0.16))
    save("select", tone(520, 0.05, 0.14))
    save("coin", concat(tone(1046, 0.035, 0.1), tone(1568, 0.07, 0.09)))
    save("build", concat(tone(523, 0.055, 0.2), tone(659, 0.055, 0.2),
                         tone(784, 0.09, 0.2)))
    save("upgrade", concat(tone(659, 0.05, 0.18), tone(784, 0.05, 0.18),
                           tone(1046, 0.05, 0.18), tone(1318, 0.11, 0.18)))
    save("error", concat(tone(196, 0.07, 0.16, shape="saw"), tone(147, 0.11, 0.16, shape="saw")))


if __name__ == "__main__":
    build()
