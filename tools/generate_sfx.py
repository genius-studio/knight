#!/usr/bin/env python3
"""Exhibition-grade deterministic procedural audio & adaptive Ori orchestral BGM.

Round 2 Upgrades (Audio Critic Sign-Off):
  - Deterministic zlib.crc32 seeds (zero PYTHONHASHSEED drift)
  - True phase-accumulated pitch envelopes (no chirp/phase artifacts)
  - Circular wrapping lowpass filter + circular shimmer reverb (zero loop-seam click!)
  - Fixed Dm / Bb / Gm / A7 boss harmony (no G#5 clash over pedal)
  - RMS-matched stereo BGM loudness across Sanctuary / Explore / Boss
  - New tactile foley: footstep, land_thud, focus_channel, dive_windup
"""

import math
import os
import random
import struct
import wave
import zlib

SR = 44100
OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "audio")


def det_seed(name: str) -> int:
    return zlib.crc32(name.encode("utf-8")) & 0xFFFFFFFF


def clamp(v: float, lo: float = -1.0, hi: float = 1.0) -> float:
    return lo if v < lo else (hi if v > hi else v)


def rms_normalize(samples: list[float], target_rms: float = 0.16, max_peak: float = 0.88) -> list[float]:
    if not samples:
        return samples
    sq = sum(s * s for s in samples) / len(samples)
    cur_rms = math.sqrt(max(sq, 1e-10))
    gain = target_rms / cur_rms
    peak = max(abs(s) for s in samples) * gain
    if peak > max_peak:
        gain *= max_peak / peak
    return [s * gain for s in samples]


def write_wav_mono(filename: str, samples: list[float], peak_target: float = 0.84) -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    path = os.path.join(OUT_DIR, filename)
    # Apply universal 8ms raised-cosine tail fade to prevent end-of-sample clicks (A5)
    fade_n = min(len(samples), int(SR * 0.008))
    if fade_n > 1:
        samples = samples[:]
        for k in range(fade_n):
            t = k / (fade_n - 1)
            samples[len(samples) - fade_n + k] *= 0.5 * (1.0 + math.cos(math.pi * t))
    peak = max((abs(s) for s in samples), default=1.0)
    scale = min(1.0, peak_target / max(peak, 1e-6))
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        buf = bytearray()
        for s in samples:
            buf.extend(struct.pack("<h", int(clamp(s * scale) * 32767)))
        wf.writeframes(buf)


def write_wav_stereo_bgm(filename: str, left: list[float], right: list[float], target_rms: float = 0.14) -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    path = os.path.join(OUT_DIR, filename)
    n = len(left)
    sq = (sum(x * x for x in left) + sum(x * x for x in right)) / max(2 * n, 1)
    cur_rms = math.sqrt(max(sq, 1e-10))
    gain = target_rms / cur_rms
    peak = max(max(abs(x) for x in left), max(abs(x) for x in right)) * gain
    if peak > 0.86:
        gain *= 0.86 / peak
    with wave.open(path, "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        buf = bytearray()
        for l, r in zip(left, right):
            buf.extend(struct.pack("<hh", int(clamp(l * gain) * 32767), int(clamp(r * gain) * 32767)))
        wf.writeframes(buf)


def env_ad(t: float, attack: float, decay: float) -> float:
    if t < 0.0:
        return 0.0
    if t < attack:
        return t / max(attack, 1e-5)
    return math.exp(-(t - attack) / max(decay, 1e-5))


def lowpass(samples: list[float], alpha: float, circular: bool = False) -> list[float]:
    if not samples:
        return samples
    acc = 0.0
    if circular:
        # Pre-warm filter using final 0.15s so sample 0 wraps seamlessly!
        warm = min(len(samples), int(SR * 0.15))
        for x in samples[-warm:]:
            acc += alpha * (x - acc)
    out = [0.0] * len(samples)
    for i, x in enumerate(samples):
        acc += alpha * (x - acc)
        out[i] = acc
    return out


def highpass(samples: list[float], alpha: float = 0.985, circular: bool = False) -> list[float]:
    out = [0.0] * len(samples)
    prev_x = 0.0
    prev_y = 0.0
    if circular and samples:
        warm = min(len(samples), 4096)
        for x in samples[-warm:]:
            y = alpha * (prev_y + x - prev_x)
            prev_x = x
            prev_y = y
    for i, x in enumerate(samples):
        y = alpha * (prev_y + x - prev_x)
        out[i] = y
        prev_x = x
        prev_y = y
    return out


def apply_circular_reverb(left: list[float], right: list[float], mix: float = 0.28) -> tuple[list[float], list[float]]:
    n = len(left)
    out_l = left[:]
    out_r = right[:]
    taps = [(0.113, 0.34), (0.179, 0.26), (0.271, 0.20), (0.419, 0.14)]
    for delay_s, fb in taps:
        d = int(delay_s * SR)
        g = fb * mix
        for i in range(n):
            j = (i - d) % n
            out_l[i] += right[j] * g
            out_r[i] += left[j] * g
    return out_l, out_r


def add_stereo_note(left: list[float], right: list[float], start_s: float, dur_s: float, freq: float, amp: float, pan: float, voice: str = "harp") -> None:
    n = len(left)
    start_i = int(start_s * SR)
    length = int(dur_s * SR)
    # Equal-power panning law
    gl = amp * math.cos(pan * math.pi * 0.5)
    gr = amp * math.sin(pan * math.pi * 0.5)
    phase = 0.0
    for k in range(length):
        idx = (start_i + k) % n
        t = k / SR
        p = t / max(dur_s, 1e-4)
        if voice == "harp":
            env = env_ad(t, 0.006, dur_s * 0.44)
            s = math.sin(2 * math.pi * freq * t) + 0.30 * math.sin(4 * math.pi * freq * t) * math.exp(-t * 3.8) + 0.10 * math.sin(6 * math.pi * freq * t) * math.exp(-t * 6.5)
        elif voice == "piano":
            env = env_ad(t, 0.010, dur_s * 0.58)
            s = math.sin(2 * math.pi * freq * t) + 0.26 * math.sin(4 * math.pi * freq * t) * math.exp(-t * 2.4) + 0.09 * math.sin(6 * math.pi * freq * t) * math.exp(-t * 4.8)
        elif voice == "flute":
            vib = 1.0 + 0.0045 * math.sin(2 * math.pi * 5.2 * t) * min(1.0, t * 4.0)
            phase += 2.0 * math.pi * freq * vib / SR
            env = math.sin(math.pi * min(1.0, p ** 0.72))
            s = math.sin(phase) * 0.78 + 0.18 * math.sin(phase * 2.0) + 0.06 * math.sin(phase * 3.0)
        elif voice == "string":
            env = math.sin(math.pi * min(1.0, p)) ** 0.60
            # Detuned stereo-chorus ensemble warmth
            s = (
                math.sin(2 * math.pi * freq * 0.997 * t)
                + math.sin(2 * math.pi * freq * 1.003 * t)
                + 0.42 * math.sin(4 * math.pi * freq * t)
                + 0.16 * math.sin(6 * math.pi * freq * t)
            ) * 0.38
        elif voice == "drum":
            # TRUE phase-accumulated pitch envelope (clean punch, zero chirp artifact!)
            f_cur = freq * math.exp(-t * 16.0) + 42.0
            phase += 2.0 * math.pi * f_cur / SR
            env = env_ad(t, 0.002, dur_s * 0.30)
            s = math.sin(phase)
        elif voice == "bell":
            # Crystalline glass-harp bell (1.0 / 2.0 / 3.0 / 4.08 shimmering partials)
            env = env_ad(t, 0.003, dur_s * 0.50)
            s = (
                math.sin(2.0 * math.pi * freq * t) * 0.62
                + math.sin(2.0 * math.pi * freq * 2.0 * t) * 0.24 * math.exp(-t * 3.2)
                + math.sin(2.0 * math.pi * freq * 3.0 * t) * 0.14 * math.exp(-t * 5.6)
                + math.sin(2.0 * math.pi * freq * 4.08 * t) * 0.09 * math.exp(-t * 8.4)
            )
        else:
            env = env_ad(t, 0.01, dur_s * 0.4)
            s = math.sin(2 * math.pi * freq * t)
        left[idx] += s * env * gl
        right[idx] += s * env * gr


# === Adaptive Ori-Style Stereo Orchestral Music Loops (16s seamless) ===

def gen_bgm_sanctuary() -> None:
    dur = 16.0
    n = int(SR * dur)
    L, R = [0.0] * n, [0.0] * n
    chords = [
        (0.0, [146.83, 220.00, 261.63, 329.63]),
        (4.0, [116.54, 174.61, 220.00, 293.66]),
        (8.0, [174.61, 220.00, 261.63, 329.63]),
        (12.0, [130.81, 196.00, 261.63, 293.66]),
    ]
    for start, notes in chords:
        for i, f in enumerate(notes):
            add_stereo_note(L, R, start, 4.3, f, 0.072 if i == 0 else 0.052, 0.2 + 0.2 * i, "string")
    for bar, (_, notes) in enumerate(chords):
        arp = notes + [notes[1] * 2.0, notes[2] * 2.0, notes[3] * 2.0, notes[2] * 2.0]
        for step, f in enumerate(arp):
            add_stereo_note(L, R, bar * 4.0 + step * 0.5, 1.9, f * 2.0, 0.052, 0.15 + (step % 4) * 0.23, "harp")
    melody = [
        (0.5, 587.33, 1.8), (2.5, 659.25, 1.2), (3.5, 698.46, 1.8),
        (5.5, 587.33, 2.0), (8.5, 523.25, 1.6), (10.0, 659.25, 1.4),
        (11.5, 783.99, 2.2), (14.0, 659.25, 2.0),
    ]
    for s, f, d in melody:
        add_stereo_note(L, R, s, d, f, 0.095, 0.50, "piano")
    L, R = apply_circular_reverb(L, R, 0.34)
    L, R = lowpass(L, 0.44, circular=True), lowpass(R, 0.44, circular=True)
    write_wav_stereo_bgm("bgm_sanctuary.wav", L, R, target_rms=0.13)


def gen_bgm_explore() -> None:
    dur = 16.0
    n = int(SR * dur)
    L, R = [0.0] * n, [0.0] * n
    chords = [
        (0.0, [146.83, 220.00, 293.66, 349.23]),
        (4.0, [130.81, 196.00, 261.63, 329.63]),
        (8.0, [116.54, 174.61, 233.08, 293.66]),
        (12.0, [130.81, 196.00, 246.94, 329.63]),
    ]
    for start, notes in chords:
        for i, f in enumerate(notes):
            add_stereo_note(L, R, start, 4.15, f, 0.062 if i == 0 else 0.044, 0.18 + i * 0.21, "string")
        for s_idx in range(8):
            f = notes[s_idx % len(notes)] * (2.0 if s_idx >= 4 else 1.0)
            add_stereo_note(L, R, start + s_idx * 0.5, 1.15, f, 0.058, 0.18 + (s_idx % 3) * 0.32, "harp")
    flute_line = [
        (0.25, 587.33, 1.2), (1.5, 698.46, 1.0), (2.5, 880.00, 1.3),
        (4.25, 783.99, 1.1), (5.5, 659.25, 1.2), (6.75, 523.25, 1.0),
        (8.25, 587.33, 1.4), (9.75, 698.46, 1.0), (10.75, 783.99, 1.1),
        (12.25, 880.00, 1.5), (13.75, 783.99, 1.0), (14.75, 659.25, 1.1),
    ]
    for s, f, d in flute_line:
        add_stereo_note(L, R, s, d, f, 0.092, 0.52, "flute")
    for beat in range(16):
        add_stereo_note(L, R, beat * 1.0, 0.28, 120.0 if beat % 2 == 0 else 88.0, 0.065, 0.5, "drum")
    L, R = apply_circular_reverb(L, R, 0.28)
    L, R = lowpass(L, 0.50, circular=True), lowpass(R, 0.50, circular=True)
    write_wav_stereo_bgm("bgm_explore.wav", L, R, target_rms=0.14)


def gen_bgm_boss() -> None:
    dur = 16.0
    n = int(SR * dur)
    L, R = [0.0] * n, [0.0] * n
    # Pure Dm -> Bb -> Gm -> A(minor/dominant feel, NO G#5 clash!)
    roots = [73.42, 73.42, 58.27, 58.27, 98.00, 98.00, 110.00, 110.00]
    for bar, rf in enumerate(roots):
        start = bar * 2.0
        for step in range(8):
            f = rf * (2.0 if step in (2, 5, 7) else 1.0)
            add_stereo_note(L, R, start + step * 0.25, 0.24, f, 0.092, 0.35 if step % 2 == 0 else 0.65, "string")
        add_stereo_note(L, R, start, 0.42, 138.0, 0.16, 0.5, "drum")
        add_stereo_note(L, R, start + 0.75, 0.32, 98.0, 0.11, 0.35, "drum")
        add_stereo_note(L, R, start + 1.0, 0.38, 122.0, 0.14, 0.65, "drum")
        add_stereo_note(L, R, start + 1.5, 0.28, 88.0, 0.12, 0.5, "drum")
    lead = [
        (0.0, 587.33, 1.4), (1.5, 698.46, 0.5), (2.0, 659.25, 1.4), (3.5, 587.33, 0.5),
        (4.0, 466.16, 1.5), (5.5, 587.33, 0.5), (6.0, 523.25, 1.8),
        (8.0, 783.99, 1.2), (9.25, 698.46, 0.75), (10.0, 659.25, 1.5),
        (12.0, 880.00, 1.4), (13.5, 783.99, 0.8), (14.3, 659.25, 1.5), # Clean A/E resolution!
    ]
    for s, f, d in lead:
        add_stereo_note(L, R, s, d, f, 0.092, 0.48, "flute")
        add_stereo_note(L, R, s, d, f * 0.5, 0.056, 0.54, "string")
    L, R = apply_circular_reverb(L, R, 0.22)
    L, R = lowpass(L, 0.56, circular=True), lowpass(R, 0.56, circular=True)
    write_wav_stereo_bgm("bgm_boss.wav", L, R, target_rms=0.145)


# === Authentic Hollow Knight Combat, Movement & Foley SFX ===

def gen_slash(filename: str, f_start: float, f_end: float, dur: float, bright: float = 0.62) -> None:
    """Dry metallic steel-whip nail swoosh (tight bandpass air slice + crisp zing, zero boom)."""
    rng = random.Random(det_seed(filename))
    n = int(SR * dur)
    noise = highpass(lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], bright), 0.90)
    air_tail = highpass(lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.38), 0.95)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        p = t / dur
        env = (math.sin(math.pi * min(1.0, p ** 0.72)) ** 1.15) * math.exp(-p * 1.65)
        freq = f_start * ((f_end / f_start) ** p)
        phase += 2.0 * math.pi * freq / SR
        zing = (math.sin(phase) * 0.22 + math.sin(phase * 2.42) * 0.11) * math.exp(-p * 2.8)
        out.append((zing + noise[i] * 0.88 + air_tail[i] * 0.45) * env)
    write_wav_mono(filename, out, 0.82)


def gen_cyclone_slash() -> None:
    """3 rapid cyclic steel-whip arcs matching Cyclone Slash multi-hit cadence."""
    rng = random.Random(det_seed("cyclone_slash"))
    dur = 0.38
    n = int(SR * dur)
    noise = highpass(lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.68), 0.90)
    out = [0.0] * n
    for pulse in range(3):
        start_i = int(pulse * 0.11 * SR)
        plen = int(0.12 * SR)
        ph = 0.0
        for k in range(plen):
            idx = start_i + k
            if idx >= n:
                break
            t = k / SR
            p = k / plen
            env = math.sin(math.pi * min(1.0, p ** 0.7)) * math.exp(-p * 1.5)
            f = (1180.0 + pulse * 110.0) * math.exp(-p * 1.3) + 280.0
            ph += 2.0 * math.pi * f / SR
            out[idx] += (math.sin(ph) * 0.22 + noise[idx] * 0.92) * env
    write_wav_mono("cyclone_slash.wav", out, 0.84)


def gen_hit(filename: str, crit: bool = False, armor: bool = False) -> None:
    rng = random.Random(det_seed(filename))
    if armor:
        # Sharp bright Hollow Knight needle tink / sword_hit_reject!
        dur = 0.17
        n = int(SR * dur)
        click_n = highpass(lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.85), 0.78)
        out = []
        freqs = [2200.0, 3340.0, 4920.0]
        for i in range(n):
            t = i / SR
            ring = sum(math.sin(2.0 * math.pi * f * t) * (0.44 / (k + 1)) * math.exp(-t * (18.0 + k * 9.0)) for k, f in enumerate(freqs))
            click = click_n[i] * env_ad(t, 0.0005, 0.010) * 0.95
            out.append(ring + click)
        write_wav_mono(filename, out, 0.86)
        return
    # Organic carapace-crunch + crisp wet mid-snap + tight Sub-bass chest punch (60-115Hz)
    dur = 0.18 if crit else 0.13
    n = int(SR * dur)
    snap = highpass(lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.72), 0.84)
    crunch = highpass(lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.42), 0.92)
    out = []
    phase = 0.0
    sub_phase = 0.0
    for i in range(n):
        t = i / SR
        f = (210.0 if crit else 145.0) * math.exp(-t * 30.0) + 48.0
        phase += 2.0 * math.pi * f / SR
        punch = math.sin(phase) * env_ad(t, 0.001, 0.036)
        f_sub = (118.0 if crit else 102.0) * math.exp(-t * 22.0) + 44.0
        sub_phase += 2.0 * math.pi * f_sub / SR
        sub = math.sin(sub_phase) * env_ad(t, 0.002, 0.095 if crit else 0.062) * (0.68 if crit else 0.42)
        wet = (snap[i] * env_ad(t, 0.0008, 0.018) * 0.90) + (crunch[i] * env_ad(t, 0.004, 0.042) * 0.65)
        chime = 0.0
        if crit:
            chime = (math.sin(2.0 * math.pi * 1568.0 * t) * 0.24 + math.sin(2.0 * math.pi * 2349.0 * t) * 0.14) * env_ad(t, 0.002, 0.068)
        out.append(punch * 0.76 + sub + wet + chime)
    write_wav_mono(filename, out, 0.90 if crit else 0.88)


def gen_parry_clang() -> None:
    """Resonant dual-blade Hollow Knight steel SHING-CLANG + chesty Sub-bass impact."""
    rng = random.Random(det_seed("parry_clang"))
    dur = 0.48
    n = int(SR * dur)
    spark = highpass(lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.88), 0.75)
    out = []
    freqs = [1180.0, 1770.0, 2640.0, 3820.0]
    crack_phase = 0.0
    sub_phase = 0.0
    for i in range(n):
        t = i / SR
        ring = sum(
            (math.sin(2.0 * math.pi * f * t) + 0.35 * math.sin(2.0 * math.pi * (f * 1.008) * t))
            * (0.34 / (k + 1)) * math.exp(-t * (5.2 + k * 3.4))
            for k, f in enumerate(freqs)
        )
        f_crack = 520.0 * math.exp(-t * 42.0) + 140.0
        crack_phase += 2.0 * math.pi * f_crack / SR
        crack = math.sin(crack_phase) * env_ad(t, 0.0008, 0.022) * 0.78 + spark[i] * env_ad(t, 0.0005, 0.016) * 0.72
        f_sub = 122.0 * math.exp(-t * 18.0) + 46.0
        sub_phase += 2.0 * math.pi * f_sub / SR
        sub = math.sin(sub_phase) * env_ad(t, 0.002, 0.12) * 0.56
        out.append(ring + crack + sub)
    write_wav_mono("parry_clang.wav", out, 0.90)


def gen_mothwing_dash() -> None:
    """Crisp fabric cloak-snap + aerodynamic wind burst (zero synth beep)."""
    rng = random.Random(det_seed("mothwing_dash"))
    dur = 0.19
    n = int(SR * dur)
    whoosh = highpass(lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.56), 0.90)
    snap = highpass(lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.78), 0.82)
    out = []
    ph = 0.0
    for i in range(n):
        t = i / SR
        p = t / dur
        ph += 2.0 * math.pi * (240.0 * math.exp(-p * 3.5) + 72.0) / SR
        env = env_ad(t, 0.006, 0.075) * (1.0 - p * 0.25)
        s = whoosh[i] * 0.95 * env + snap[i] * env_ad(t, 0.001, 0.018) * 0.75 + math.sin(ph) * 0.22 * env
        out.append(s)
    write_wav_mono("dash.wav", out, 0.84)


def gen_shade_cloak() -> None:
    """Deep haunting void-whoosh + shadowy low sweep."""
    rng = random.Random(det_seed("shade_cloak"))
    dur = 0.28
    n = int(SR * dur)
    low_air = lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.24)
    whisper = highpass(lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.52), 0.93)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        p = t / dur
        f = 260.0 * math.exp(-p * 3.0) + 52.0
        phase += 2.0 * math.pi * f / SR
        env = env_ad(t, 0.008, 0.12)
        out.append((math.sin(phase) * 0.62 + low_air[i] * 0.96 + whisper[i] * 0.42) * env)
    write_wav_mono("shade_cloak.wav", out, 0.86)


def gen_spell_wave(filename: str, f0: float, f1: float, dur: float, roar_mix: float = 0.6, shriek: bool = False) -> None:
    rng = random.Random(det_seed(filename))
    n = int(SR * dur)
    noise = highpass(lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.58 if shriek else 0.48), 0.94)
    out = []
    ph1 = 0.0
    ph2 = 0.0
    for i in range(n):
        t = i / SR
        p = t / dur
        vib = math.sin(2.0 * math.pi * 22.0 * t) * 16.0
        f = f0 * ((f1 / f0) ** p) + vib
        ph1 += 2.0 * math.pi * f / SR
        ph2 += 2.0 * math.pi * (f * 1.498) / SR
        env = env_ad(t, 0.010, dur * 0.42)
        voice = math.sin(ph1) * 0.48 + math.sin(ph2) * (0.34 if shriek else 0.22)
        if shriek:
            voice += math.sin(ph1 * 2.01) * 0.22
        out.append((voice + noise[i] * roar_mix) * env)
    write_wav_mono(filename, out, 0.86)


def gen_jump(filename: str, dur: float = 0.095, pogo: bool = False) -> None:
    """Crisp soft cloth-and-boot air hop (zero cartoon synth beep!)."""
    rng = random.Random(det_seed(filename))
    n = int(SR * dur)
    puff = highpass(lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.44), 0.91)
    out = []
    ph = 0.0
    for i in range(n):
        t = i / SR
        p = t / dur
        env = env_ad(t, 0.005, dur * 0.36) * (1.0 - p * 0.28)
        f = (440.0 + 380.0 * p) if pogo else (190.0 * math.exp(-p * 2.2) + 88.0)
        ph += 2.0 * math.pi * f / SR
        s = puff[i] * (0.72 if not pogo else 0.55) + math.sin(ph) * (0.34 if not pogo else 0.46)
        if pogo:
            s += (math.sin(2.0 * math.pi * 1680.0 * t) * 0.30 + math.sin(2.0 * math.pi * 2480.0 * t) * 0.16) * math.exp(-t * 28.0)
        out.append(s * env)
    write_wav_mono(filename, out, 0.78)


def gen_monarch_wings() -> None:
    """Two rapid gossamer moth-wingbeat air-flutters + delicate silver-crystal shimmer."""
    rng = random.Random(det_seed("double_jump"))
    dur = 0.32
    n = int(SR * dur)
    air = highpass(lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.52), 0.92)
    out = [0.0] * n
    # Two rapid silky wingbeat bursts at 0.0s & 0.055s
    for start_s, amp in [(0.0, 0.88), (0.055, 0.72)]:
        si = int(start_s * SR)
        blen = int(0.14 * SR)
        for k in range(blen):
            idx = si + k
            if idx >= n:
                break
            p = k / blen
            env = math.sin(math.pi * min(1.0, p ** 0.65)) * math.exp(-p * 1.4)
            out[idx] += air[idx] * amp * env
    # Delicate ethereal pale-silver shimmer
    for f, a, d in [(987.77, 0.12, 0.18), (1318.5, 0.10, 0.22), (1975.5, 0.06, 0.16)]:
        for i in range(n):
            t = i / SR
            out[i] += math.sin(2.0 * math.pi * f * t) * a * env_ad(t, 0.014, d)
    write_wav_mono("double_jump.wav", out, 0.82)


def gen_mask_hurt() -> None:
    """Sharp visceral HK shell/glass mask-crack + low stagger thud."""
    rng = random.Random(det_seed("player_hurt"))
    dur = 0.26
    n = int(SR * dur)
    crack_n = highpass(lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.82), 0.80)
    out = []
    ph = 0.0
    for i in range(n):
        t = i / SR
        ph += 2.0 * math.pi * (165.0 * math.exp(-t * 18.0) + 46.0) / SR
        thud = math.sin(ph) * env_ad(t, 0.002, 0.095) * 0.92
        glass = (math.sin(2.0 * math.pi * 1760.0 * t) * 0.26 + math.sin(2.0 * math.pi * 2920.0 * t) * 0.20) * env_ad(t, 0.001, 0.042)
        crunch = crack_n[i] * env_ad(t, 0.001, 0.032) * 0.88
        out.append(thud + glass + crunch)
    write_wav_mono("player_hurt.wav", out, 0.88)


def gen_geo_clink() -> None:
    """Tiny crisp bright metallic Geo coin clink."""
    dur = 0.095
    n = int(SR * dur)
    out = []
    for i in range(n):
        t = i / SR
        env = env_ad(t, 0.001, 0.026)
        s = math.sin(2.0 * math.pi * 2650.0 * t) * 0.62 + math.sin(2.0 * math.pi * 4180.0 * t) * 0.36
        out.append(s * env)
    write_wav_mono("mote_pickup.wav", out, 0.72)


def gen_ui_tick() -> None:
    """Delicate dry ivory/wood UI cursor tick."""
    rng = random.Random(det_seed("ui_move"))
    dur = 0.042
    n = int(SR * dur)
    noise = highpass(lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.58), 0.86)
    out = []
    for i in range(n):
        t = i / SR
        env = env_ad(t, 0.001, 0.011)
        out.append((math.sin(2.0 * math.pi * 920.0 * t) * 0.48 + noise[i] * 0.44) * env)
    write_wav_mono("ui_move.wav", out, 0.64)


def gen_chime_seq(filename: str, freqs: list[float], step: float, decay: float) -> None:
    dur = step * len(freqs) + decay * 2.8
    n = int(SR * dur)
    out = [0.0] * n
    for idx, f in enumerate(freqs):
        start = int(idx * step * SR)
        for i in range(start, n):
            t = (i - start) / SR
            env = env_ad(t, 0.005, decay)
            out[i] += (math.sin(2.0 * math.pi * f * t) * 0.62 + math.sin(2.0 * math.pi * f * 2.0 * t) * 0.18 + math.sin(2.0 * math.pi * f * 3.0 * t) * 0.08 * math.exp(-t * 8.0)) * env
    write_wav_mono(filename, out, 0.80)


def gen_wall_slide() -> None:
    """Soft dry stone-and-cloak friction scrape for Mantis Claw wall sliding."""
    rng = random.Random(det_seed("wall_slide"))
    dur = 0.16
    n = int(SR * dur)
    grain = highpass(lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.44), 0.88)
    out = []
    for i in range(n):
        t = i / SR
        p = t / dur
        env = math.sin(math.pi * min(1.0, p ** 0.7)) * (0.72 + 0.28 * math.sin(2.0 * math.pi * 24.0 * t))
        out.append(grain[i] * env)
    write_wav_mono("wall_slide.wav", out, 0.56)


def gen_foley_tap(filename: str, f0: float, dur: float, noise_mix: float = 0.62) -> None:
    rng = random.Random(det_seed(filename))
    n = int(SR * dur)
    noise = highpass(lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.30), 0.88)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        phase += 2.0 * math.pi * (f0 * math.exp(-t * 32.0) + 46.0) / SR
        env = env_ad(t, 0.002, dur * 0.28)
        out.append((math.sin(phase) * (1.0 - noise_mix) + noise[i] * noise_mix) * env)
    write_wav_mono(filename, out, 0.70)


def gen_telegraph_melee() -> None:
    """Fast crisp metallic/claw draw + rising transient (~0.18s) for agile melee wind-ups."""
    rng = random.Random(det_seed("telegraph_melee"))
    dur = 0.18
    n = int(SR * dur)
    scrape = highpass(lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.52), 0.86)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        p = t / dur
        f = 520.0 + 780.0 * (p ** 1.35)
        phase += 2.0 * math.pi * f / SR
        env = math.sin(math.pi * min(1.0, p ** 0.6)) * (0.45 + 0.55 * p)
        tone = math.sin(phase) * 0.58 + math.sin(phase * 2.02) * 0.22
        out.append((tone + scrape[i] * 0.42) * env)
    write_wav_mono("telegraph_melee.wav", out, 0.78)


def gen_telegraph_heavy() -> None:
    """Resonant bronze/stone chime + rumble (~0.28s) audible even on small speakers (>300 Hz)."""
    rng = random.Random(det_seed("telegraph_heavy"))
    dur = 0.28
    n = int(SR * dur)
    rumble = highpass(lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.34), 0.90)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        p = t / dur
        f = 195.0 - 30.0 * p + math.sin(2.0 * math.pi * 12.0 * t) * 4.0
        phase += 2.0 * math.pi * f / SR
        env = math.sin(math.pi * min(1.0, p ** 0.65)) * (0.55 + 0.45 * p)
        body = (
            math.sin(phase) * 0.34
            + math.sin(phase * 2.0) * 0.24
            + math.sin(phase * 4.0) * 0.42
            + math.sin(phase * 6.02) * 0.26
        )
        out.append((body + rumble[i] * 0.42) * env)
    write_wav_mono("telegraph_heavy.wav", out, 0.86)


def gen_telegraph_ranged() -> None:
    """Crystalline rising chime shimmer (~0.22s) for ranged projectile charge-ups."""
    dur = 0.22
    n = int(SR * dur)
    out = []
    p1 = 0.0
    p2 = 0.0
    for i in range(n):
        t = i / SR
        p = t / dur
        f1 = 740.0 + 420.0 * (p ** 1.15)
        f2 = f1 * 1.5
        p1 += 2.0 * math.pi * f1 / SR
        p2 += 2.0 * math.pi * f2 / SR
        shimmer = 0.78 + 0.22 * math.sin(2.0 * math.pi * 26.0 * t)
        env = env_ad(t, 0.018, 0.13) * (0.45 + 0.55 * p)
        out.append((math.sin(p1) * 0.60 + math.sin(p2) * 0.32 + math.sin(p1 * 2.0) * 0.14) * shimmer * env)
    write_wav_mono("telegraph_ranged.wav", out, 0.86)


def gen_telegraph_boss() -> None:
    """Ominous layered harmonic swell (~0.34s) with crisp >600 Hz alert presence."""
    rng = random.Random(det_seed("telegraph_boss"))
    dur = 0.34
    n = int(SR * dur)
    air = highpass(lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.32), 0.88)
    out = []
    p_low = 0.0
    p_mid = 0.0
    p_hi = 0.0
    for i in range(n):
        t = i / SR
        p = t / dur
        f_low = 110.0 * (1.0 + 0.26 * p)
        f_mid = 349.23 * (1.0 + 0.18 * p)
        f_hi = 622.25 * (1.0 + 0.14 * p)
        p_low += 2.0 * math.pi * f_low / SR
        p_mid += 2.0 * math.pi * f_mid / SR
        p_hi += 2.0 * math.pi * f_hi / SR
        env = math.sin(math.pi * min(1.0, p ** 0.72)) * (0.35 + 0.65 * p)
        sig = (
            math.sin(p_low) * 0.30
            + math.sin(p_mid) * 0.36
            + math.sin(p_hi) * 0.44 * (0.35 + 0.65 * p)
            + math.sin(p_hi * 2.0) * 0.26 * (p ** 0.6)
            + air[i] * 0.36
        )
        out.append(sig * env)
    write_wav_mono("telegraph_boss.wav", out, 0.88)


def gen_flame_vent_hiss() -> None:
    """Pressurized ember-steam hiss (~0.26s) for environmental flame vents (A4)."""
    rng = random.Random(det_seed("flame_vent_hiss"))
    dur = 0.26
    n = int(SR * dur)
    steam = highpass(lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.38), 0.82)
    out = []
    for i in range(n):
        t = i / SR
        p = t / dur
        env = math.sin(math.pi * min(1.0, p ** 0.6))
        out.append(steam[i] * env)
    write_wav_mono("flame_vent_hiss.wav", out, 0.72)


def gen_boss_roar() -> None:
    rng = random.Random(det_seed("boss_roar"))
    dur = 0.95
    n = int(SR * dur)
    noise = lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.16)
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        p = t / dur
        f = 108.0 * (1.0 - 0.36 * p) + math.sin(2 * math.pi * 6.5 * t) * 9.0
        phase += 2.0 * math.pi * f / SR
        env = math.sin(math.pi * min(1.0, p ** 0.7)) * 0.95
        growl = math.sin(phase) + 0.5 * math.sin(phase * 1.5) + 0.25 * math.sin(phase * 2.01)
        out.append((growl * 0.58 + noise[i] * 0.85) * env)
    write_wav_mono("boss_roar.wav", out)


def gen_bgm_conservatory() -> None:
    dur = 16.0
    n = int(SR * dur)
    L, R = [0.0] * n, [0.0] * n
    # F#m -> D -> E -> C#m crystalline glass-conservatory progression
    chords = [
        (0.0, [185.00, 220.00, 277.18, 369.99]),
        (4.0, [146.83, 220.00, 293.66, 369.99]),
        (8.0, [164.81, 246.94, 329.63, 415.30]),
        (12.0, [138.59, 207.65, 277.18, 329.63]),
    ]
    for start, notes in chords:
        for i, f in enumerate(notes):
            add_stereo_note(L, R, start, 4.15, f, 0.056 if i == 0 else 0.040, 0.16 + i * 0.22, "string")
        # Shimmering glass-harp arpeggios
        for s_idx in range(16):
            f = notes[s_idx % len(notes)] * (4.0 if s_idx % 4 == 3 else 2.0)
            add_stereo_note(L, R, start + s_idx * 0.25, 0.92, f, 0.036, 0.20 + (s_idx % 4) * 0.20, "bell")
    lead = [
        (0.5, 739.99, 1.3), (2.0, 659.25, 1.2), (3.25, 554.37, 0.9),
        (4.5, 587.33, 1.4), (6.0, 739.99, 1.1), (7.25, 880.00, 1.1),
        (8.5, 830.61, 1.3), (10.0, 659.25, 1.2), (11.25, 739.99, 0.9),
        (12.5, 659.25, 1.4), (14.0, 554.37, 1.8),
    ]
    for s, f, d in lead:
        add_stereo_note(L, R, s, d, f, 0.072, 0.50, "flute")
    L, R = apply_circular_reverb(L, R, 0.36)
    L, R = lowpass(L, 0.62, circular=True), lowpass(R, 0.62, circular=True)
    write_wav_stereo_bgm("bgm_conservatory.wav", L, R, target_rms=0.135)


def gen_bgm_ashen_spire() -> None:
    """16s seamless stereo orchestral loop for Biome 3 (Ashen Spire) in D Dorian/Phrygian."""
    dur = 16.0
    n = int(SR * dur)
    L, R = [0.0] * n, [0.0] * n
    # Dm -> Bb -> Gm -> A7 regal gilded-cathedral progression
    chords = [
        (0.0, [146.83, 174.61, 220.00, 293.66]),
        (4.0, [116.54, 174.61, 233.08, 293.66]),
        (8.0, [196.00, 233.08, 293.66, 392.00]),
        (12.0, [110.00, 164.81, 220.00, 277.18]),
    ]
    for start, notes in chords:
        for i, f in enumerate(notes):
            add_stereo_note(L, R, start, 4.18, f, 0.064 if i == 0 else 0.044, 0.14 + i * 0.24, "string")
        # Deep obsidian cello ostinato
        for beat in range(8):
            add_stereo_note(L, R, start + beat * 0.5, 0.42, notes[0] * (0.5 if beat % 2 == 0 else 1.0), 0.072, 0.36, "string")
        # Celestial golden chime arpeggio
        for s_idx in range(8):
            f = notes[s_idx % len(notes)] * 2.0
            add_stereo_note(L, R, start + s_idx * 0.5, 1.05, f, 0.036, 0.22 + (s_idx % 4) * 0.18, "bell")
    lead = [
        (0.5, 587.33, 1.4), (2.25, 659.25, 1.1), (3.5, 523.25, 0.8),
        (4.5, 466.16, 1.6), (6.5, 587.33, 1.3),
        (8.5, 783.99, 1.4), (10.25, 698.46, 1.1), (11.5, 587.33, 0.9),
        (12.5, 554.37, 1.6), (14.25, 659.25, 1.5),
    ]
    for s, f, d in lead:
        add_stereo_note(L, R, s, d, f, 0.076, 0.52, "flute")
    L, R = apply_circular_reverb(L, R, 0.38)
    L, R = lowpass(L, 0.64, circular=True), lowpass(R, 0.64, circular=True)
    write_wav_stereo_bgm("bgm_ashen_spire.wav", L, R, target_rms=0.14)


def gen_bgm_combat_layer() -> None:
    dur = 16.0
    n = int(SR * dur)
    L, R = [0.0] * n, [0.0] * n
    rng = random.Random(det_seed("bgm_combat_layer"))
    # 100% unpitched phase-locked orchestral percussion (taiko/frame-drum/rim/shaker)
    # ZERO pitched strings so it layers cleanly over BOTH bgm_explore and bgm_conservatory!
    for beat in range(32):
        t = beat * 0.5
        if beat % 4 == 0:
            # Deep taiko / frame-drum downbeat
            add_stereo_note(L, R, t, 0.38, 112.0, 0.16, 0.50, "drum")
        elif beat % 2 == 0:
            # Alternating low tom accent
            add_stereo_note(L, R, t, 0.24, 86.0, 0.10, 0.34 if beat % 4 == 2 else 0.66, "drum")
        else:
            # Subtle syncopated ghost frame-drum
            add_stereo_note(L, R, t, 0.15, 148.0, 0.058, 0.64 if (beat // 2) % 2 == 0 else 0.36, "drum")

    # Deterministic bandpass-filtered shaker (16th-note pulse) + woody rim clicks
    raw_noise = [rng.uniform(-1.0, 1.0) for _ in range(n)]
    shaker_src = highpass(lowpass(raw_noise, 0.42, circular=True), 0.90)
    rim_src = highpass(lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.30, circular=True), 0.82)
    for step in range(64):
        start_i = int(step * 0.25 * SR)
        accent = 1.0 if step % 4 == 2 else (0.68 if step % 2 == 0 else 0.44)
        pan = 0.28 if step % 2 == 0 else 0.72
        gl = math.cos(pan * math.pi * 0.5)
        gr = math.sin(pan * math.pi * 0.5)
        sh_len = int(0.065 * SR)
        for k in range(sh_len):
            idx = (start_i + k) % n
            tk = k / SR
            env = env_ad(tk, 0.004, 0.022)
            v = shaker_src[idx] * env * 0.11 * accent
            L[idx] += v * gl
            R[idx] += v * gr
        if step % 8 in (3, 6):
            rim_len = int(0.042 * SR)
            r_pan = 0.62 if step % 8 == 3 else 0.38
            rgl = math.cos(r_pan * math.pi * 0.5)
            rgr = math.sin(r_pan * math.pi * 0.5)
            for k in range(rim_len):
                idx = (start_i + k) % n
                tk = k / SR
                env = env_ad(tk, 0.001, 0.011)
                v = rim_src[idx] * env * 0.16
                L[idx] += v * rgl
                R[idx] += v * rgr

    L, R = apply_circular_reverb(L, R, 0.18)
    L, R = lowpass(L, 0.50, circular=True), lowpass(R, 0.50, circular=True)
    write_wav_stereo_bgm("bgm_combat_layer.wav", L, R, target_rms=0.12)


def gen_ambient_glimmerwood() -> None:
    """Seamless 16s stereo twilight forest breeze, gentle brook shimmer & sparse distant chimes."""
    dur = 16.0
    n = int(SR * dur)
    rng = random.Random(det_seed("ambient_glimmerwood"))
    wind_l = lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.045, circular=True)
    wind_r = lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.045, circular=True)
    brook_l = highpass(lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.16, circular=True), 0.96, circular=True)
    brook_r = highpass(lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.16, circular=True), 0.96, circular=True)
    L, R = [0.0] * n, [0.0] * n
    for i in range(n):
        t = i / SR
        swell_l = 0.62 + 0.38 * math.sin(2.0 * math.pi * t / dur + 0.4)
        swell_r = 0.62 + 0.38 * math.sin(2.0 * math.pi * t / dur + 2.1)
        L[i] = wind_l[i] * 0.85 * swell_l + brook_l[i] * 0.24 * (0.75 + 0.25 * math.sin(2.0 * math.pi * 2.0 * t / dur))
        R[i] = wind_r[i] * 0.85 * swell_r + brook_r[i] * 0.24 * (0.75 + 0.25 * math.cos(2.0 * math.pi * 2.0 * t / dur))
    # Sparse distant forest harmonic chimes
    for t_s, freq, pan in [(2.2, 1046.50, 0.22), (7.8, 1318.51, 0.78), (12.6, 880.00, 0.38)]:
        add_stereo_note(L, R, t_s, 2.2, freq, 0.018, pan, "bell")
    L, R = apply_circular_reverb(L, R, 0.34)
    L, R = lowpass(L, 0.42, circular=True), lowpass(R, 0.42, circular=True)
    write_wav_stereo_bgm("ambient_glimmerwood.wav", L, R, target_rms=0.075)


def gen_ambient_conservatory() -> None:
    """Seamless 16s stereo resonant glass-hall air with faint crystalline F#m shimmer partials."""
    dur = 16.0
    n = int(SR * dur)
    rng = random.Random(det_seed("ambient_conservatory"))
    air_l = highpass(lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.14, circular=True), 0.965, circular=True)
    air_r = highpass(lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.14, circular=True), 0.965, circular=True)
    L, R = [0.0] * n, [0.0] * n
    freqs = [(739.99, 0.032, 0.0), (880.00, 0.024, 1.6), (1108.73, 0.020, 3.1)]  # F#5, A5, C#6
    q_freqs = [(round(f * dur) / dur, round(f * 1.0018 * dur) / dur, amp, ph) for f, amp, ph in freqs]
    for i in range(n):
        t = i / SR
        mod_l = 0.58 + 0.42 * math.sin(2.0 * math.pi * t / dur)
        mod_r = 0.58 + 0.42 * math.sin(2.0 * math.pi * t / dur + 1.8)
        sh_l = 0.0
        sh_r = 0.0
        for f_l, f_r, amp, ph in q_freqs:
            w = 0.55 + 0.45 * math.sin(2.0 * math.pi * 2.0 * t / dur + ph)
            sh_l += math.sin(2.0 * math.pi * f_l * t + ph) * amp * w
            sh_r += math.sin(2.0 * math.pi * f_r * t + ph + 0.7) * amp * w
        L[i] = air_l[i] * 0.72 * mod_l + sh_l
        R[i] = air_r[i] * 0.72 * mod_r + sh_r
    for t_s, freq, pan in [(1.5, 1479.98, 0.72), (6.4, 1108.73, 0.25), (11.2, 1760.00, 0.62)]:
        add_stereo_note(L, R, t_s, 2.6, freq, 0.016, pan, "bell")
    L, R = apply_circular_reverb(L, R, 0.44)
    L, R = lowpass(L, 0.52, circular=True), lowpass(R, 0.52, circular=True)
    write_wav_stereo_bgm("ambient_conservatory.wav", L, R, target_rms=0.075)


def gen_ambient_ashen_spire() -> None:
    """Seamless 16s stereo volcanic ash rumble, hollow spire wind & sparse dry ember crackles."""
    dur = 16.0
    n = int(SR * dur)
    rng = random.Random(det_seed("ambient_ashen_spire"))
    rum_l = lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.022, circular=True)
    rum_r = lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.022, circular=True)
    wind_l = highpass(lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.09, circular=True), 0.975, circular=True)
    wind_r = highpass(lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.09, circular=True), 0.975, circular=True)
    L, R = [0.0] * n, [0.0] * n
    for i in range(n):
        t = i / SR
        swell_l = 0.66 + 0.34 * math.sin(2.0 * math.pi * t / dur + 0.2)
        swell_r = 0.66 + 0.34 * math.sin(2.0 * math.pi * t / dur + 2.4)
        L[i] = rum_l[i] * 1.15 * swell_l + wind_l[i] * 0.42 * swell_r
        R[i] = rum_r[i] * 1.15 * swell_r + wind_r[i] * 0.42 * swell_l
    # Sparse dry ember crackles
    crackle_src = highpass([rng.uniform(-1.0, 1.0) for _ in range(int(0.018 * SR))], 0.72)
    for _ in range(28):
        start_i = rng.randrange(0, n)
        pan = rng.uniform(0.18, 0.82)
        amp = rng.uniform(0.06, 0.16)
        gl = math.cos(pan * math.pi * 0.5) * amp
        gr = math.sin(pan * math.pi * 0.5) * amp
        c_len = rng.randrange(int(0.004 * SR), len(crackle_src))
        for k in range(c_len):
            idx = (start_i + k) % n
            env = math.exp(-k / (0.0022 * SR))
            v = crackle_src[k] * env
            L[idx] += v * gl
            R[idx] += v * gr
    L, R = apply_circular_reverb(L, R, 0.28)
    L, R = lowpass(L, 0.38, circular=True), lowpass(R, 0.38, circular=True)
    write_wav_stereo_bgm("ambient_ashen_spire.wav", L, R, target_rms=0.075)


def gen_material_footsteps() -> None:
    """Three biome-matched surface footsteps (moss, conservatory glass/stone, ashen basalt)."""
    # Soft earthy moss thud
    rng = random.Random(det_seed("footstep_moss"))
    dur = 0.055
    n = int(SR * dur)
    soil = lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.22)
    out = []
    ph = 0.0
    for i in range(n):
        t = i / SR
        ph += 2.0 * math.pi * (125.0 * math.exp(-t * 28.0) + 46.0) / SR
        out.append((math.sin(ph) * 0.68 + soil[i] * 0.55) * env_ad(t, 0.0025, 0.018))
    write_wav_mono("footstep_moss.wav", out, 0.66)

    # Crisp glass/marble conservatory tap
    rng2 = random.Random(det_seed("footstep_stone"))
    dur2 = 0.048
    n2 = int(SR * dur2)
    click = highpass(lowpass([rng2.uniform(-1.0, 1.0) for _ in range(n2)], 0.62), 0.80)
    out2 = []
    ph2 = 0.0
    for i in range(n2):
        t = i / SR
        ph2 += 2.0 * math.pi * (380.0 * math.exp(-t * 42.0) + 190.0) / SR
        ping = math.sin(2.0 * math.pi * 1140.0 * t) * 0.20 * env_ad(t, 0.0008, 0.011)
        out2.append((math.sin(ph2) * 0.58 + click[i] * 0.52) * env_ad(t, 0.001, 0.012) + ping)
    write_wav_mono("footstep_stone.wav", out2, 0.68)

    # Gritty charred basalt/metallic crunch
    rng3 = random.Random(det_seed("footstep_ash"))
    dur3 = 0.062
    n3 = int(SR * dur3)
    grit = highpass(lowpass([rng3.uniform(-1.0, 1.0) for _ in range(n3)], 0.46), 0.72)
    out3 = []
    ph3 = 0.0
    for i in range(n3):
        t = i / SR
        ph3 += 2.0 * math.pi * (210.0 * math.exp(-t * 32.0) + 74.0) / SR
        env = env_ad(t, 0.0015, 0.020)
        crunch = grit[i] * (0.72 + 0.28 * math.sin(2.0 * math.pi * 92.0 * t)) * env
        out3.append(math.sin(ph3) * 0.52 * env + crunch * 0.68)
    write_wav_mono("footstep_ash.wav", out3, 0.68)


def gen_boss_intro_sting() -> None:
    """~1.05s dramatic deep low-brass/sub swell + metallic shimmer rise for Boss title card."""
    rng = random.Random(det_seed("boss_intro_sting"))
    dur = 1.05
    n = int(SR * dur)
    air = highpass(lowpass([rng.uniform(-1.0, 1.0) for _ in range(n)], 0.40), 0.88)
    out = []
    p_sub = 0.0
    p_brass = 0.0
    p_fifth = 0.0
    for i in range(n):
        t = i / SR
        p = t / dur
        swell = math.sin(math.pi * min(1.0, p ** 0.55)) * math.exp(-max(0.0, p - 0.62) * 4.2)
        hit = env_ad(t, 0.008, 0.34)
        p_sub += 2.0 * math.pi * (55.0 * (1.0 + 0.04 * p)) / SR
        p_brass += 2.0 * math.pi * 110.0 / SR
        p_fifth += 2.0 * math.pi * 164.81 / SR
        brass = (math.sin(p_brass) * 0.55 + math.sin(p_brass * 2.0) * 0.26 + math.sin(p_fifth) * 0.32 + math.sin(p_fifth * 2.0) * 0.14) * swell
        shim = (math.sin(2.0 * math.pi * (440.0 + 440.0 * p) * t) * 0.12 + math.sin(2.0 * math.pi * (659.25 + 329.0 * p) * t) * 0.08) * (p ** 1.1) * (1.0 - max(0.0, p - 0.80) * 5.0)
        sub = math.sin(p_sub) * (0.65 * hit + 0.35 * swell)
        out.append(sub + brass * 0.56 + shim + air[i] * 0.30 * swell)
    write_wav_mono("boss_intro_sting.wav", out, 0.88)


def gen_boss_victory_fanfare() -> None:
    """~1.65s luminous Ori-style Dmaj9 harp/chime swell resolving Boss tension."""
    dur = 1.65
    n = int(SR * dur)
    out = [0.0] * n
    # Dmaj9 arpeggiated resolving chord (D4, F#4, A4, C#5, E5, D5)
    notes = [
        (0.00, 293.66, 0.34, 0.68),
        (0.09, 369.99, 0.28, 0.62),
        (0.18, 440.00, 0.28, 0.62),
        (0.27, 554.37, 0.26, 0.60),
        (0.36, 659.25, 0.26, 0.64),
        (0.46, 587.33, 0.32, 0.72),
        (0.56, 880.00, 0.22, 0.64),
    ]
    for start_s, freq, amp, decay_s in notes:
        start_i = int(start_s * SR)
        for i in range(start_i, n):
            t = (i - start_i) / SR
            env = env_ad(t, 0.014, decay_s)
            s = (
                math.sin(2.0 * math.pi * freq * t) * 0.62
                + math.sin(2.0 * math.pi * freq * 2.0 * t) * 0.22 * math.exp(-t * 2.6)
                + math.sin(2.0 * math.pi * freq * 3.0 * t) * 0.10 * math.exp(-t * 4.5)
                + math.sin(2.0 * math.pi * freq * 4.02 * t) * 0.05 * math.exp(-t * 6.5)
            )
            out[i] += s * env * amp
    # Warm low D3 pad resonance
    for i in range(n):
        t = i / SR
        p = t / dur
        pad_env = math.sin(math.pi * min(1.0, p ** 0.55)) * 0.26
        out[i] += (math.sin(2.0 * math.pi * 146.83 * t) + 0.35 * math.sin(2.0 * math.pi * 220.0 * t)) * pad_env
    # Gentle tail fade
    fade_n = int(0.18 * SR)
    for k in range(fade_n):
        out[n - 1 - k] *= k / float(fade_n)
    write_wav_mono("boss_victory_fanfare.wav", out, 0.86)


def main() -> None:
    gen_bgm_sanctuary()
    gen_bgm_explore()
    gen_bgm_boss()
    gen_bgm_conservatory()
    gen_bgm_ashen_spire()
    gen_bgm_combat_layer()
    gen_ambient_glimmerwood()
    gen_ambient_conservatory()
    gen_ambient_ashen_spire()
    gen_material_footsteps()
    gen_boss_intro_sting()
    gen_boss_victory_fanfare()

    gen_slash("slash_1.wav", 980.0, 290.0, 0.098, 0.62)
    gen_slash("slash_2.wav", 1080.0, 320.0, 0.102, 0.66)
    gen_slash("slash_3.wav", 1220.0, 240.0, 0.125, 0.68)
    gen_slash("nail_swing_up.wav", 1120.0, 360.0, 0.105, 0.64)
    gen_slash("nail_swing_down.wav", 860.0, 260.0, 0.105, 0.62)
    gen_slash("great_slash.wav", 1360.0, 190.0, 0.24, 0.74)
    gen_cyclone_slash()

    gen_hit("hit_impact.wav", crit=False, armor=False)
    gen_hit("hit_crit.wav", crit=True, armor=False)
    gen_hit("nail_hit_armor.wav", crit=False, armor=True)
    gen_parry_clang()

    gen_jump("jump.wav", 0.095, pogo=False)
    gen_monarch_wings()
    gen_jump("pogo_bounce.wav", 0.135, pogo=True)
    gen_foley_tap("footstep.wav", 150.0, 0.045, 0.68)
    gen_foley_tap("land_thud.wav", 118.0, 0.10, 0.56)
    gen_wall_slide()
    gen_mothwing_dash()
    gen_shade_cloak()

    gen_spell_wave("slam_impact.wav", 150.0, 38.0, 0.44, 0.96, shriek=False)
    gen_spell_wave("spirit_lance.wav", 760.0, 220.0, 0.34, 0.72, shriek=False)
    gen_spell_wave("spell_howling_wraiths.wav", 360.0, 1240.0, 0.34, 0.85, shriek=True)
    gen_spell_wave("spell_desolate_dive.wav", 380.0, 44.0, 0.54, 1.0, shriek=False)
    gen_spell_wave("dive_windup.wav", 520.0, 880.0, 0.16, 0.35, shriek=False)
    gen_spell_wave("focus_channel.wav", 240.0, 480.0, 0.78, 0.22, shriek=False)
    gen_spell_wave("enemy_death.wav", 260.0, 56.0, 0.32, 0.74, shriek=False)
    gen_mask_hurt()

    gen_chime_seq("enemy_telegraph.wav", [440.0, 659.25], 0.06, 0.12)
    gen_telegraph_melee()
    gen_telegraph_heavy()
    gen_telegraph_ranged()
    gen_telegraph_boss()
    gen_flame_vent_hiss()
    gen_chime_seq("nail_charge_ready.wav", [659.25, 987.77, 1318.5], 0.04, 0.24)
    gen_chime_seq("focus_complete.wav", [523.25, 659.25, 783.99, 1046.5], 0.05, 0.34)
    gen_geo_clink()
    gen_chime_seq("relic_select.wav", [523.25, 659.25, 783.99, 1046.5], 0.065, 0.34)
    gen_chime_seq("scroll_pickup.wav", [587.33, 880.0, 1174.66], 0.055, 0.32)
    gen_chime_seq("curse_accept.wav", [220.0, 207.65, 164.81], 0.09, 0.36)
    gen_chime_seq("weapon_equip.wav", [440.0, 659.25], 0.04, 0.16)
    gen_chime_seq("streak_bonus.wav", [783.99, 1046.5, 1318.5], 0.05, 0.28)
    gen_chime_seq("heal_flask.wav", [440.0, 554.37, 659.25, 880.0], 0.06, 0.28)
    gen_ui_tick()
    gen_chime_seq("ui_confirm.wav", [587.33, 880.0], 0.045, 0.16)
    gen_boss_roar()

    files = sorted(f for f in os.listdir(OUT_DIR) if f.endswith(".wav"))
    print(f"Generated {len(files)} Round-2 WAV files in {OUT_DIR}")


if __name__ == "__main__":
    main()
