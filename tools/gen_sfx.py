#!/usr/bin/env python3
"""Genera todos los sonidos provisionales del prototipo (sintetizados, sin
archivos de terceros).  Uso:  python3 tools/gen_sfx.py
Salida: assets/sfx/*.wav  (mono, 16 bits, 32 kHz)"""
import os
import wave
import numpy as np

SR = 32000
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "sfx")
rng = np.random.default_rng(7)


def t(d):
    return np.arange(int(SR * d)) / SR


def env(n, a=0.005, r=0.2, curve=2.0):
    x = np.ones(n)
    na = max(1, int(SR * a))
    x[:na] = np.linspace(0, 1, na)
    tail = np.linspace(1, 0, n - na) ** curve
    x[na:] *= tail
    return x


def sweep(d, f0, f1, shape="sine", exp=True):
    n = int(SR * d)
    k = np.linspace(0, 1, n)
    f = f0 * (f1 / f0) ** k if exp else f0 + (f1 - f0) * k
    ph = 2 * np.pi * np.cumsum(f) / SR
    if shape == "sine":
        return np.sin(ph)
    if shape == "square":
        return np.sign(np.sin(ph))
    if shape == "saw":
        return 2 * ((ph / (2 * np.pi)) % 1) - 1
    if shape == "tri":
        return 2 * np.abs(2 * ((ph / (2 * np.pi)) % 1) - 1) - 1
    raise ValueError(shape)


def tone(d, f, shape="sine"):
    return sweep(d, f, f, shape)


def noise(d):
    return rng.uniform(-1, 1, int(SR * d))


def lp(x, cutoff):
    a = np.exp(-2 * np.pi * cutoff / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i, v in enumerate(x):
        acc = a * acc + (1 - a) * v
        y[i] = acc
    return y


def hp(x, cutoff):
    return x - lp(x, cutoff)


def mix(*parts):
    n = max(len(p) for p in parts)
    y = np.zeros(n)
    for p in parts:
        y[: len(p)] += p
    return y


def at(x, delay):
    return np.concatenate([np.zeros(int(SR * delay)), x])


def save(name, x, vol=0.9):
    x = np.asarray(x, dtype=np.float64)
    peak = np.max(np.abs(x)) or 1.0
    x = np.tanh(x / peak * 1.4) / np.tanh(1.4) * vol
    n = min(len(x), int(SR * 0.004))
    x[-n:] *= np.linspace(1, 0, n)
    data = (x * 32767).astype("<i2")
    os.makedirs(OUT, exist_ok=True)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


def thump(d, f0, f1, amt=1.0):
    return sweep(d, f0, f1) * env(int(SR * d), 0.002, d, 2.5) * amt


def crack(d, cutoff, amt=1.0):
    return hp(noise(d), cutoff) * env(int(SR * d), 0.001, d, 3.0) * amt


def bell(d, f, amt=1.0):
    n = int(SR * d)
    return (tone(d, f) + 0.5 * tone(d, f * 2.01) + 0.25 * tone(d, f * 3.02)) * env(n, 0.003, d, 3.0) * amt


def main():
    # Golpes
    save("hit", mix(thump(0.16, 220, 60, 1.0), crack(0.07, 1800, 0.8)))
    save("crit", mix(thump(0.26, 260, 45, 1.2), crack(0.12, 1200, 1.0),
                     at(bell(0.25, 1760, 0.35), 0.01)))
    save("special", mix(thump(0.6, 160, 30, 1.5), lp(noise(0.6), 900) * env(int(SR * 0.6), 0.002, 0.6, 2) * 1.2,
                        crack(0.2, 2500, 0.8), at(thump(0.3, 90, 35, 1.0), 0.08)))
    save("dodge", hp(lp(noise(0.22), 2600), 500) * np.sin(np.linspace(0, np.pi, int(SR * 0.22))) ** 2 * 1.2, 0.6)
    save("block", mix(bell(0.4, 620, 1.0), bell(0.4, 931, 0.7), crack(0.05, 3000, 0.7)))
    save("whiff", hp(lp(noise(0.14), 1800), 400) * np.sin(np.linspace(0, np.pi, int(SR * 0.14))) ** 2, 0.35)

    # Glifos
    shimmer = mix(*[at(bell(0.35, f, 0.5), i * 0.025) for i, f in enumerate([1320, 1760, 2640])])
    save("cast", shimmer, 0.6)
    zap = sweep(0.32, 2400, 180, "saw") * (0.6 + 0.4 * np.sign(tone(0.32, 47))) * env(int(SR * 0.32), 0.001, 0.32, 1.5)
    save("rayo", mix(zap, crack(0.3, 3000, 0.9), at(thump(0.25, 140, 40, 1.0), 0.03)))
    hum = (sweep(0.5, 220, 660, "tri") + 0.5 * sweep(0.5, 330, 990, "sine")) * env(int(SR * 0.5), 0.05, 0.45, 1.2)
    save("escudo", mix(hum, at(bell(0.4, 1320, 0.6), 0.18)), 0.8)
    save("curar", mix(*[at(bell(0.45, f, 0.7), i * 0.09) for i, f in enumerate([660, 880, 1100, 1320])]), 0.75)
    whoosh = hp(lp(noise(0.4), 3500), 300) * np.linspace(0.1, 1, int(SR * 0.4)) ** 2
    save("acelerar", mix(whoosh * 0.8, sweep(0.4, 300, 1800, "saw") * env(int(SR * 0.4), 0.2, 0.2, 1.0) * 0.4,
                         at(crack(0.06, 4000, 0.5), 0.38)), 0.8)
    wob = np.sin(2 * np.pi * (500 + 250 * np.sin(2 * np.pi * 11 * t(0.5))) * t(0.5)) * env(int(SR * 0.5), 0.005, 0.5, 1.2)
    save("aturdir", mix(wob, thump(0.2, 180, 60, 0.8), at(bell(0.3, 1980, 0.3), 0.1)), 0.8)
    save("contra", mix(bell(0.5, 1244, 0.9), bell(0.5, 1865, 0.6), crack(0.04, 5000, 1.0),
                       at(sweep(0.18, 500, 2200, "saw") * env(int(SR * 0.18), 0.01, 0.17, 1) * 0.35, 0.03)))
    rise = sweep(0.28, 120, 900, "saw") * np.linspace(0.1, 1, int(SR * 0.28)) ** 2 * 0.5
    boom = mix(thump(0.9, 130, 26, 1.7), lp(noise(0.9), 700) * env(int(SR * 0.9), 0.002, 0.9, 2) * 1.3,
               crack(0.25, 2000, 1.0), bell(0.8, 440, 0.3), bell(0.8, 554, 0.25))
    save("remate", mix(rise, at(boom, 0.26)), 0.95)

    # Avisos e interfaz
    beep = tone(0.09, 1040, "square") * env(int(SR * 0.09), 0.003, 0.08, 1) * 0.5
    save("warn", mix(beep, at(beep, 0.13), at(tone(0.14, 1390, "square") * env(int(SR * 0.14), 0.003, 0.13, 1) * 0.5, 0.26)), 0.55)
    save("deny", mix(tone(0.09, 196, "square") * env(int(SR * 0.09)), at(tone(0.14, 147, "square") * env(int(SR * 0.14)), 0.09)) * 0.5, 0.45)
    save("tick", bell(0.08, 1568, 0.6), 0.35)
    save("ready", mix(bell(0.18, 988, 0.6), at(bell(0.22, 1480, 0.6), 0.05)), 0.35)
    chg = (sweep(0.9, 110, 880, "saw") * 0.5 + sweep(0.9, 165, 1320, "tri") * 0.5) * np.linspace(0.15, 1, int(SR * 0.9)) ** 1.5
    save("charge", lp(chg, 3000) * (0.8 + 0.2 * np.sign(tone(0.9, 31))), 0.6)
    save("stun", mix(*[at(bell(0.2, f, 0.5), i * 0.06) for i, f in enumerate([1568, 1244, 988])]), 0.5)
    save("cut", mix(crack(0.1, 2500, 1.0), sweep(0.3, 1400, 200, "square") * env(int(SR * 0.3), 0.002, 0.3, 1.5) * 0.4), 0.7)
    save("furia", mix(sweep(0.9, 180, 520, "saw") * env(int(SR * 0.9), 0.3, 0.5, 1) * 0.6,
                      at(thump(0.5, 110, 35, 1.3), 0.5), lp(noise(0.9), 500) * env(int(SR * 0.9), 0.4, 0.5, 1) * 0.5), 0.8)
    save("ko", mix(thump(1.2, 120, 22, 1.6), lp(noise(1.2), 500) * env(int(SR * 1.2), 0.003, 1.2, 2) * 1.2,
                   at(bell(1.0, 220, 0.4), 0.05)), 0.95)
    gong = mix(bell(1.0, 196, 1.0), bell(1.0, 293, 0.5), thump(0.4, 150, 50, 0.8))
    save("start", gong, 0.8)
    win = mix(*[at(bell(0.5, f, 0.8) + tone(0.5, f, "tri")[: int(SR * 0.5)] * env(int(SR * 0.5), 0.01, 0.45, 1.5) * 0.3, d)
                for f, d in [(523, 0.0), (659, 0.13), (784, 0.26), (1047, 0.42), (784, 0.62), (1047, 0.74)]])
    save("win", win, 0.8)
    lose = mix(*[at(tone(0.5, f, "tri") * env(int(SR * 0.5), 0.01, 0.48, 1.3) * 0.8, d)
                 for f, d in [(392, 0.0), (349, 0.25), (311, 0.5), (233, 0.8)]])
    save("lose", lose, 0.7)

    # Música de pelea: bucle de 8 compases a 150 bpm (provisional).
    bpm = 150.0
    beat = 60.0 / bpm
    bars = 8
    total = int(SR * beat * 4 * bars)
    m = np.zeros(total + SR)

    def put(x, when, vol=1.0):
        i = int(SR * when)
        m[i: i + len(x)] += x * vol

    kick = thump(0.22, 150, 40, 1.0)
    snare = mix(crack(0.14, 1500, 0.8), thump(0.1, 240, 150, 0.4))
    hat = crack(0.035, 6000, 0.35)
    roots = [55.0, 55.0, 43.65, 49.0, 55.0, 55.0, 65.41, 49.0]      # La, La, Fa, Sol, La, La, Do, Sol
    for b in range(bars):
        t0 = b * 4 * beat
        for q in range(4):
            put(kick, t0 + q * beat, 0.9)
            if q in (1, 3):
                put(snare, t0 + q * beat, 0.7)
        for e in range(8):
            put(hat, t0 + e * beat / 2, 0.5 if e % 2 else 0.25)
        root = roots[b]
        for s in range(16):
            if s % 4 == 0:
                continue
            f = root * (2 if s % 8 in (3, 6) else 1)
            n = lp(tone(beat / 4 * 0.9, f, "saw"), 700) * env(int(SR * beat / 4 * 0.9), 0.004, beat / 4 * 0.85, 1.2)
            put(n, t0 + s * beat / 4, 0.55)
        arp = [4, 6, 8, 6, 4, 6, 9, 6] if b % 2 == 0 else [4, 6, 8, 12, 8, 6, 4, 3]
        for e in range(8):
            f = root * arp[e]
            n = tone(beat / 2 * 0.6, f, "square") * env(int(SR * beat / 2 * 0.6), 0.004, beat / 2 * 0.55, 1.6)
            put(lp(n, 2600), t0 + e * beat / 2, 0.16)
    loop = m[:total].copy()
    loop[: SR] += m[total: total + SR]          # la cola del final cae al principio: bucle sin corte
    save("music", loop, 0.6)
    print("ok ->", os.path.abspath(OUT))


if __name__ == "__main__":
    main()
