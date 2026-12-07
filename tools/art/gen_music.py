"""Cozy campus background music, written out by hand and synthesised.

Run: python tools/art/gen_music.py
Writes assets/music/campus_day.ogg - a seamless 32-bar loop at 100 BPM
(76.8 s), 44.1 kHz stereo.

The arrangement is a warm Rhodes-and-brushes school theme in C major: a
ii-V-I with sevenths, a written lead melody, a counter-line on a soft bell, a
walking-ish bass and a light kit. Everything is synthesised (additive / FM),
then sent through a synthetic hall reverb and a dotted-eighth echo. All tails
are wrapped back to the start of the buffer, so the loop has no seam.
"""
from __future__ import annotations

import math
import os
import subprocess
import tempfile
import wave

import numpy as np

RATE = 44100
BPM = 100.0
BEAT = 60.0 / BPM
BAR = 4.0 * BEAT
BARS = 32
LOOP = BARS * BAR
N = int(round(LOOP * RATE))
SWING = 0.07  # beats the off-beat eighth is pushed late

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "music")
OUT_OGG = os.path.join(OUT_DIR, "campus_day.ogg")
RNG = np.random.default_rng(7)


# --------------------------------------------------------------------- notes
def f_of(midi: float) -> float:
    return 440.0 * 2.0 ** ((midi - 69.0) / 12.0)


def n(name: str) -> int:
    """'C4' -> 60."""
    base = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
    return base[name[0]] + 12 * (int(name[1:]) + 1)


def t_of(bar: int, beat: float) -> float:
    return bar * BAR + beat * BEAT


# ------------------------------------------------------------------ envelopes
def env_exp(nsamp: int, attack: float, tau: float) -> np.ndarray:
    t = np.arange(nsamp, dtype=np.float32) / RATE
    a = np.clip(t / max(attack, 1e-4), 0.0, 1.0)
    e = a * np.exp(-t / max(tau, 1e-3))
    tail = min(nsamp, int(0.012 * RATE))
    if tail > 1:
        e[-tail:] *= np.linspace(1.0, 0.0, tail) ** 2
    return e.astype(np.float32)


def env_hold(nsamp: int, hold: float, attack: float, release: float) -> np.ndarray:
    t = np.arange(nsamp, dtype=np.float32) / RATE
    e = np.clip(t / max(attack, 1e-4), 0.0, 1.0)
    e *= 0.86 + 0.14 * np.exp(-t / 0.10)
    r = np.clip((hold + release - t) / max(release, 1e-3), 0.0, 1.0)
    return (e * r * r * (3.0 - 2.0 * r)).astype(np.float32)


# --------------------------------------------------------------------- voices
def voice_ep(freq: float, dur: float, vel: float) -> np.ndarray:
    """Rhodes-ish electric piano: FM body and a short metallic tine."""
    nsamp = max(64, int((dur + 0.40) * RATE))
    t = np.arange(nsamp, dtype=np.float32) / RATE
    mod = np.sin(2 * np.pi * freq * 2.0 * t) * 0.85 * np.exp(-t / 0.045)
    body = np.sin(2 * np.pi * freq * t + mod)
    tine = np.sin(2 * np.pi * freq * 3.0 * t) * 0.16 * np.exp(-t / 0.06)
    sig = body * 0.85 + tine
    return (sig * env_exp(nsamp, 0.004, 0.42) * vel).astype(np.float32)


def voice_pluck(freq: float, dur: float, vel: float) -> np.ndarray:
    """Soft harp/marimba pluck for the counter-line."""
    nsamp = max(64, int((dur + 0.45) * RATE))
    t = np.arange(nsamp, dtype=np.float32) / RATE
    sig = np.zeros(nsamp, dtype=np.float32)
    for k, amp in ((1, 1.0), (2, 0.35), (3, 0.16), (5, 0.07)):
        sig += (amp * np.sin(2 * np.pi * freq * k * t)).astype(np.float32)
    return (sig * env_exp(nsamp, 0.003, 0.30) * vel * 0.8).astype(np.float32)


def voice_bass(freq: float, dur: float, vel: float) -> np.ndarray:
    nsamp = max(64, int((dur + 0.12) * RATE))
    t = np.arange(nsamp, dtype=np.float32) / RATE
    sig = np.sin(2 * np.pi * freq * t)
    sig += 0.38 * np.sin(2 * np.pi * freq * 2.0 * t)
    sig += 0.10 * np.sin(2 * np.pi * freq * 3.0 * t)
    sig = np.tanh(sig * 1.35) * 0.9
    click = int(0.008 * RATE)
    sig[:click] += RNG.standard_normal(click) * 0.10 * np.linspace(1.0, 0.0, click)
    return (sig * env_exp(nsamp, 0.005, 0.30) * vel).astype(np.float32)


def voice_pad(freqs, dur: float, vel: float) -> np.ndarray:
    """Slow, detuned pad holding the chord underneath."""
    nsamp = max(64, int((dur + 0.85) * RATE))
    t = np.arange(nsamp, dtype=np.float32) / RATE
    sig = np.zeros(nsamp, dtype=np.float32)
    for i, f in enumerate(freqs):
        for det in (0.9968, 1.0, 1.0032):
            sig += np.sin(2 * np.pi * f * det * t + i * 1.7).astype(np.float32)
    sig /= max(1, len(freqs) * 3)
    env = np.clip(t / 0.55, 0.0, 1.0) ** 1.5
    r = np.clip((dur + 0.80 - t) / 0.80, 0.0, 1.0)
    env = env * (r * r * (3.0 - 2.0 * r))
    return (sig * env * vel).astype(np.float32)


def voice_lead(freq: float, dur: float, vel: float) -> np.ndarray:
    """Mellow pulse lead: few harmonics, gentle vibrato."""
    nsamp = max(64, int((dur + 0.28) * RATE))
    t = np.arange(nsamp, dtype=np.float32) / RATE
    vib = 1.0 + 0.0035 * np.sin(2 * np.pi * 5.1 * t) * np.clip((t - 0.14) / 0.25, 0.0, 1.0)
    phase = 2 * np.pi * np.cumsum(freq * vib) / RATE
    sig = np.zeros(nsamp, dtype=np.float32)
    top = max(1, min(9, int(7600 / max(freq, 1.0))))
    for k in range(1, top + 1):
        sig += (np.sin(phase * k) / (k ** 1.45)).astype(np.float32)
    peak = float(np.max(np.abs(sig))) or 1.0
    return (sig / peak * env_hold(nsamp, dur, 0.035, 0.16) * vel * 0.85).astype(np.float32)


# ---------------------------------------------------------------------- drums
def noise(nsamp: int) -> np.ndarray:
    return RNG.standard_normal(nsamp).astype(np.float32)


def hp(x: np.ndarray, passes: int = 2) -> np.ndarray:
    for _ in range(passes):
        x = np.diff(x, prepend=x[:1])
    return x.astype(np.float32)


def drum_kick(vel: float) -> np.ndarray:
    nsamp = int(0.34 * RATE)
    t = np.arange(nsamp, dtype=np.float32) / RATE
    f = 46.0 + 108.0 * np.exp(-t / 0.042)
    phase = 2 * np.pi * np.cumsum(f) / RATE
    sig = np.sin(phase) * np.exp(-t / 0.15)
    beater = noise(int(0.007 * RATE)) * 0.22 * np.exp(-t[: int(0.007 * RATE)] / 0.003)
    sig[: len(beater)] += beater
    sig = np.tanh(sig * 1.2)
    return (sig * env_exp(nsamp, 0.002, 0.30) * vel).astype(np.float32)


def drum_brush(vel: float) -> np.ndarray:
    nsamp = int(0.19 * RATE)
    t = np.arange(nsamp, dtype=np.float32) / RATE
    body = np.sin(2 * np.pi * 186.0 * t) * 0.35
    air = hp(noise(nsamp), 1) * 0.55
    sig = (body + air) * np.exp(-t / 0.050)
    return (sig * vel * 0.7).astype(np.float32)


def drum_hat(vel: float, open_hat: bool = False) -> np.ndarray:
    nsamp = int((0.18 if open_hat else 0.055) * RATE)
    t = np.arange(nsamp, dtype=np.float32) / RATE
    sig = hp(noise(nsamp), 2)
    return (sig * np.exp(-t / (0.075 if open_hat else 0.016)) * vel * 0.5).astype(np.float32)


def drum_shaker(vel: float) -> np.ndarray:
    nsamp = int(0.06 * RATE)
    t = np.arange(nsamp, dtype=np.float32) / RATE
    sig = hp(noise(nsamp), 1)
    sig = np.convolve(sig, np.ones(3, dtype=np.float32) / 3.0, mode="same")
    return (sig * np.exp(-t / 0.020) * vel * 0.55).astype(np.float32)


# -------------------------------------------------------------------- mixing
MASTER = np.zeros((N, 2), dtype=np.float32)
SEND = np.zeros((N, 2), dtype=np.float32)


def pan_gains(pan: float):
    a = (pan + 1.0) * math.pi * 0.25
    return math.cos(a), math.sin(a)


def place(buf, sig: np.ndarray, at: float, pan: float, gain: float, send: float = 0.0):
    start = int(round(at * RATE)) % N
    gl, gr = pan_gains(pan)
    first = min(len(sig), N - start)
    if first > 0:
        buf[start:start + first, 0] += sig[:first] * gain * gl
        buf[start:start + first, 1] += sig[:first] * gain * gr
        if send > 0.0:
            SEND[start:start + first, 0] += sig[:first] * gain * send * gl
            SEND[start:start + first, 1] += sig[:first] * gain * send * gr
    rest = sig[first:]
    i = 0
    while i < len(rest):
        k = min(len(rest) - i, N)
        buf[i:i + k, 0] += rest[i:i + k] * gain * gl
        buf[i:i + k, 1] += rest[i:i + k] * gain * gr
        if send > 0.0:
            SEND[i:i + k, 0] += rest[i:i + k] * gain * send * gl
            SEND[i:i + k, 1] += rest[i:i + k] * gain * send * gr
        i += k


def render(make, events, pan, send):
    buf = np.zeros((N, 2), dtype=np.float32)
    for at, dur, midi, vel in events:
        place(buf, make(f_of(midi), dur, vel), at, pan, 1.0, send)
    return buf


def rms_db(buf: np.ndarray) -> float:
    r = float(np.sqrt(np.mean(buf.astype(np.float64) ** 2)))
    return 20.0 * math.log10(max(r, 1e-9))


def set_rms(buf: np.ndarray, target_db: float) -> np.ndarray:
    cur = rms_db(buf)
    return (buf * (10.0 ** ((target_db - cur) / 20.0))).astype(np.float32)


# ------------------------------------------------------------------- material
# 16-bar harmony, played twice: warm ii-V-I motion with the sevenths left in.
CHORDS = [
    ([60, 64, 67, 71], 36),  # Cmaj9
    ([57, 60, 64, 67], 33),  # Am9
    ([53, 57, 60, 64], 41),  # Fmaj9
    ([55, 59, 62, 65], 43),  # G13
    ([52, 55, 59, 62], 40),  # Em7
    ([57, 61, 64, 67], 33),  # A7
    ([50, 53, 57, 60], 38),  # Dm9
    ([55, 59, 62, 65], 43),  # G7
    ([53, 57, 60, 64], 41),  # Fmaj9
    ([55, 59, 62, 65], 43),  # G13
    ([52, 55, 59, 62], 40),  # Em7
    ([57, 60, 64, 67], 33),  # Am9
    ([50, 53, 57, 60], 38),  # Dm9
    ([55, 59, 62, 65], 43),  # G7
    ([60, 64, 67, 71], 36),  # Cmaj9
    ([55, 59, 62, 65], 43),  # G7
]


def chord_of(bar: int):
    return CHORDS[bar % 16]


# Lead melodies, one phrase per 8-bar block: (beat in block, dur, midi).
P1 = [
    (0.0, 0.5, 74), (0.5, 0.5, 76), (1.0, 1.0, 79), (2.5, 0.5, 76), (3.0, 1.0, 74),
    (4.0, 0.5, 72), (4.5, 0.5, 76), (5.0, 0.5, 79), (5.5, 0.5, 81), (6.0, 1.75, 81),
    (8.0, 0.5, 79), (8.5, 0.5, 76), (9.0, 1.0, 72), (10.0, 0.5, 69), (10.5, 1.5, 72),
    (12.0, 1.0, 71), (13.0, 0.5, 74), (13.5, 0.5, 76), (14.0, 0.5, 74), (14.5, 1.5, 71),
    (16.0, 0.5, 76), (16.5, 0.5, 79), (17.0, 1.0, 83), (18.0, 0.5, 81), (18.5, 0.5, 79),
    (19.0, 1.0, 76),
    (20.0, 1.0, 81), (21.0, 0.5, 79), (21.5, 0.5, 76), (22.0, 1.0, 73), (23.0, 1.0, 76),
    (24.0, 1.0, 74), (25.0, 1.0, 77), (26.0, 0.5, 76), (26.5, 0.5, 74), (27.0, 1.0, 72),
    (28.0, 0.5, 71), (28.5, 0.5, 74), (29.0, 1.0, 79), (30.0, 0.5, 77), (30.5, 0.5, 74),
    (31.0, 1.0, 71),
]

P2 = [
    (0.0, 0.5, 77), (0.5, 0.5, 79), (1.0, 1.0, 81), (2.0, 0.5, 79), (2.5, 0.5, 77),
    (3.0, 1.0, 76),
    (4.0, 1.0, 74), (5.0, 0.5, 76), (5.5, 0.5, 79), (6.0, 1.5, 83),
    (8.0, 0.5, 81), (8.5, 0.5, 79), (9.0, 1.0, 76), (10.0, 0.5, 79), (10.5, 0.5, 83),
    (11.0, 1.0, 81),
    (12.0, 1.5, 79), (13.5, 0.5, 76), (14.0, 0.5, 72), (14.5, 0.5, 76), (15.0, 1.0, 79),
    (16.0, 0.5, 77), (16.5, 0.5, 76), (17.0, 1.0, 74), (18.0, 0.5, 72), (18.5, 1.5, 69),
    (20.0, 1.0, 71), (21.0, 0.5, 74), (21.5, 0.5, 77), (22.0, 1.0, 79),
    (24.0, 0.5, 76), (24.5, 0.5, 74), (25.0, 1.0, 72), (26.0, 2.0, 67),
    (28.0, 1.0, 74), (29.0, 1.0, 71), (30.0, 1.0, 67), (31.0, 0.5, 71), (31.5, 0.5, 74),
]

P3 = [
    (0.0, 1.0, 72), (1.0, 0.5, 74), (1.5, 0.5, 76), (2.0, 1.5, 79),
    (4.0, 0.5, 76), (4.5, 0.5, 72), (5.0, 1.0, 69), (6.0, 0.5, 72), (6.5, 0.5, 76),
    (7.0, 1.0, 79),
    (8.0, 1.0, 77), (9.0, 1.0, 76), (10.0, 0.5, 74), (10.5, 0.5, 72), (11.0, 1.0, 69),
    (12.0, 1.5, 71), (13.5, 0.5, 74), (14.0, 1.0, 79), (15.0, 0.5, 77), (15.5, 0.5, 74),
    (16.0, 0.5, 76), (16.5, 0.5, 79), (17.0, 1.0, 83), (18.0, 0.5, 81), (18.5, 0.5, 79),
    (19.0, 1.0, 76),
    (20.0, 1.0, 73), (21.0, 0.5, 76), (21.5, 0.5, 81), (22.0, 1.5, 79),
    (24.0, 0.5, 77), (24.5, 0.5, 76), (25.0, 1.0, 74), (26.0, 1.0, 72), (27.0, 1.0, 74),
    (28.0, 1.0, 79), (29.0, 0.5, 77), (29.5, 0.5, 74), (30.0, 1.5, 71),
]

BLOCKS = [
    # (bars, phrase, lead vel, intensity, bell, arp skips)
    (0, P1, 0.44, 0.25, True, (3,)),
    (8, P2, 0.72, 0.95, False, ()),
    (16, P3, 0.58, 0.55, True, (1, 3, 5, 7)),
    (24, P2, 0.80, 1.0, False, ()),
]


# --------------------------------------------------------------------- build
def build_events():
    keys, bass_l, les, lead, bells, drums = [], [], [], [], [], []

    for block, phrase, vel, intensity, use_bell, arp_skip in BLOCKS:
        for b in range(8):
            bar = block + b
            tones, root = chord_of(bar)
            tones = sorted(tones)
            ext = tones + [tones[0] + 12, tones[1] + 12, tones[2] + 12]
            arp = [0, 2, 4, 6, 4, 2, 1, 2]
            acc = [0.85, 0.55, 0.70, 0.50, 0.80, 0.55, 0.65, 0.50]
            for i, idx in enumerate(arp):
                if i in arp_skip:
                    continue
                at = t_of(bar, i * 0.5 + (SWING if i % 2 else 0.0))
                midi = ext[idx % len(ext)] + (12 if (block == 24 and i > 4) else 0)
                keys.append((at, 0.42, midi, vel * acc[i] * 0.62))

            # pad: the chord held across the bar, plus its root an octave down
            pad_notes = tones + [tones[0] - 12]
            pad_t = t_of(bar, 0.0)
            les.append((pad_t, BAR * 0.94, [f_of(m) for m in pad_notes], 0.75 + 0.25 * intensity))

            # bass: root, octave, fifth, chromatic approach to the next bar
            next_root = chord_of(bar + 1)[1]
            approach = next_root - 1 if next_root > 1 else next_root + 1
            pattern = [(0.0, 1.55, root), (2.0, 0.85, root)]
            if intensity >= 0.9:
                pattern += [(1.5, 0.40, root + 12), (2.5, 0.40, root + 7)]
            pattern.append((3.0, 0.85, approach))
            for beat, dur, midi in pattern:
                bass_l.append((t_of(bar, beat), BEAT * dur, midi, 0.85 + 0.3 * intensity))

            # counter-line: soft bell on the off-beats of the quiet blocks
            if use_bell and b % 2 == 0:
                top = tones[-1] + 12
                bells.append((t_of(bar, 1.5), 0.55, top, 0.5))
                bells.append((t_of(bar, 3.5), 0.80, top, 0.42))

            # drums
            if intensity > 0.3:
                for beat in (0.0, 2.0):
                    drums.append(("kick", t_of(bar, beat), 0.55 + 0.35 * intensity))
                if intensity >= 0.9 and b % 4 == 3:
                    drums.append(("kick", t_of(bar, 2.75), 0.42))
            if intensity > 0.45:
                for beat in (1.0, 3.0):
                    drums.append(("brush", t_of(bar, beat), 0.42 + 0.25 * intensity))
            for i in range(8):
                accent = 1.0 if i % 2 == 0 else 0.6
                vel_h = (0.30 + 0.28 * intensity) * accent
                if intensity < 0.4 and i % 2 == 0:
                    continue
                drums.append(("hat", t_of(bar, i * 0.5 + (SWING if i % 2 else 0.0)), vel_h))
            if intensity >= 0.9 and b % 4 == 3:
                drums.append(("open", t_of(bar, 3.5), 0.28))
            if intensity >= 0.9:
                for i in range(16):
                    drums.append(("shaker", t_of(bar, i * 0.25), 0.16))

        for beat, dur, midi in phrase:
            lead.append((t_of(block, beat), BEAT * dur, midi, vel))

    # four-bar fill into the loop point, and a soft shaker swell into block 4
    for i in range(8):
        drums.append(("brush", t_of(31, 2.0 + i * 0.25), 0.16 + i * 0.045))
    for i in range(8):
        drums.append(("shaker", t_of(24, -1.0 + i * 0.25), 0.10 + i * 0.02))
    return keys, bass_l, les, lead, bells, drums


def synth_pad_group(events):
    buf = np.zeros((N, 2), dtype=np.float32)
    for at, dur, freqs, vel in events:
        sig = voice_pad(freqs, dur, vel)
        pan = 0.05 * math.sin(at * 0.7)
        place(buf, sig, at, pan, 1.0, 0.55)
    return buf


def reverb_ir(seconds: float = 1.9) -> np.ndarray:
    nsamp = int(seconds * RATE)
    t = np.arange(nsamp, dtype=np.float32) / RATE
    ir = np.zeros((nsamp, 2), dtype=np.float32)
    smooth = np.ones(5, dtype=np.float32) / 5.0
    pre = int(0.02 * RATE)
    for ch in range(2):
        nz = RNG.standard_normal(nsamp).astype(np.float32)
        for _ in range(3):
            nz = np.convolve(nz, smooth, mode="same")
        ir[pre:, ch] = nz[pre:] * np.exp(-t[pre:] / 0.42)
    ir /= math.sqrt(float(np.sum(ir.astype(np.float64) ** 2)) / 2.0)
    return ir


def conv_fft(x: np.ndarray, h: np.ndarray) -> np.ndarray:
    total = len(x) + len(h) - 1
    nfft = int(2 ** math.ceil(math.log2(total)))
    nfft = max(nfft, total)
    out = np.zeros((total, 2), dtype=np.float32)
    for ch in range(2):
        xf = np.fft.rfft(x[:, ch].astype(np.float64), nfft)
        hf = np.fft.rfft(h[:, ch].astype(np.float64), nfft)
        out[:, ch] = np.fft.irfft(xf * hf, nfft)[:total].astype(np.float32)
    return out


def wrap_into(dst: np.ndarray, src: np.ndarray):
    i = 0
    while i < len(src):
        j = i % N
        k = min(len(src) - i, N - j)
        dst[j:j + k] += src[i:i + k]
        i += k


def echo(buf: np.ndarray, delay: float = 0.45, fb: float = 0.30, taps: int = 4) -> np.ndarray:
    out = buf.copy()
    d = int(delay * RATE)
    for i in range(1, taps + 1):
        g = fb ** i
        shifted = np.roll(buf, i * d, axis=0)
        if i % 2:
            shifted = shifted[:, ::-1]
        out += shifted * g
    return out


def get_music_png_stats(x: np.ndarray):
    peak = float(np.max(np.abs(x)))
    rms = rms_db(x)
    return peak, rms


def main():
    keys_e, bass_e, pad_e, lead_e, bell_e, drum_e = build_events()
    print("notes: keys %d bass %d pad %d lead %d bell %d drums %d" % (
        len(keys_e), len(bass_e), len(pad_e), len(lead_e), len(bell_e), len(drum_e)))

    keys = render(voice_ep, keys_e, -0.18, 0.0)
    bass = render(voice_bass, bass_e, 0.0, 0.0)
    pads = synth_pad_group(pad_e)
    lead = echo(render(voice_lead, lead_e, 0.22, 0.0), 0.45, 0.28)
    bells = render(voice_pluck, bell_e, 0.45, 0.0)

    drums = np.zeros((N, 2), dtype=np.float32)
    for kind, at, vel in drum_e:
        if kind == "kick":
            place(drums, drum_kick(vel), at, 0.0, 1.0)
        elif kind == "brush":
            place(drums, drum_brush(vel), at, -0.12, 1.0)
        elif kind == "hat":
            place(drums, drum_hat(vel), at, 0.3, 1.0)
        elif kind == "open":
            place(drums, drum_hat(vel, open_hat=True), at, 0.3, 1.0)
        else:
            place(drums, drum_shaker(vel), at, -0.35, 1.0)

    stems = [
        ("bass", bass, -21.0, 0.04),
        ("keys", keys, -23.0, 0.24),
        ("pad", pads, -28.0, 0.45),
        ("lead", lead, -18.5, 0.30),
        ("bell", bells, -32.0, 0.45),
        ("drums", drums, -27.0, 0.04),
    ]
    for name, buf, target, send in stems:
        buf = set_rms(buf, target)
        print("stem %-5s rms %6.1f dB  peak %.2f" % (name, rms_db(buf), float(np.max(np.abs(buf)))))
        MASTER[:] += buf
        SEND[:] += buf * send

    # reverb from the levelled stems (their send levels were baked in on placement)
    VERB = conv_fft(SEND, reverb_ir())
    dst = np.zeros((N, 2), dtype=np.float32)
    wrap_into(dst, VERB)
    MASTER[:] += dst * 0.65

    peak, _ = get_music_png_stats(MASTER)
    if peak > 1.0:
        MASTER[:] = np.tanh(MASTER * 1.05)
    MASTER[:] = set_rms(MASTER, -18.5)
    peak, rms = get_music_png_stats(MASTER)
    if peak > 0.99:
        MASTER[:] *= 0.99 / peak
    peak, rms = get_music_png_stats(MASTER)
    print("master peak %.2f  rms %.1f dBFS  length %.1f s" % (peak, rms, N / RATE))

    write_ogg(MASTER)


def write_ogg(x: np.ndarray):
    os.makedirs(OUT_DIR, exist_ok=True)
    pcm = np.clip(x, -1.0, 1.0)
    pcm16 = (pcm * 32767.0).astype(np.int16)
    inter = np.empty((len(pcm16) * 2,), dtype=np.int16)
    inter[0::2] = pcm16[:, 0]
    inter[1::2] = pcm16[:, 1]
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        tmp_path = tmp.name
    with wave.open(tmp_path, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(inter.tobytes())
    cmd = [
        "ffmpeg", "-y", "-loglevel", "error", "-i", tmp_path,
        "-c:a", "libvorbis", "-qscale:a", "5", "-ar", str(RATE),
        OUT_OGG,
    ]
    subprocess.run(cmd, check=True)
    os.unlink(tmp_path)
    print("wrote", os.path.normpath(OUT_OGG), "%.2f MB" % (os.path.getsize(OUT_OGG) / 1e6))


if __name__ == "__main__":
    main()
