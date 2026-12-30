"""Vyrobí všechny zvuky hry: python3 assets/source/sounds.py
Výstup: assets/ShroomSounds.ogg (jeden soubor) a src/shared/Modules/SoundBank.luau (kde v něm který zvuk je).
Potřebuje numpy, scipy a ffmpeg. Pozice se při změně posunou, soubor je pak nutné nahrát na Roblox znovu."""
import os, subprocess, wave
import numpy as np
from scipy.signal import butter, sosfilt

SR = 44100
rng = np.random.default_rng(7)
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")


def T(d):
    return np.arange(int(d * SR)) / SR


def noise(d):
    return rng.uniform(-1, 1, int(d * SR))


def filt(x, lo=None, hi=None, order=2):
    if lo and hi:
        s = butter(order, [lo, hi], "band", fs=SR, output="sos")
    elif lo:
        s = butter(order, lo, "high", fs=SR, output="sos")
    else:
        s = butter(order, hi, "low", fs=SR, output="sos")
    return sosfilt(s, x)


def env(d, a=0.005, decay=6.0):
    t = T(d)
    e = np.exp(-t * decay) * np.clip(t / a, 0, 1)
    return e * np.clip((d - t) / 0.02, 0, 1)


def hump(d, a=0.3):
    t = T(d) / d
    return np.clip(t / a, 0, 1) ** 0.7 * np.clip((1 - t) / (1 - a), 0, 1) ** 1.2


def sweep(f0, f1, d, shape=1.0, wavef="sin", vib=0, vrate=6):
    t = T(d)
    f = f0 * (f1 / f0) ** ((t / d) ** shape) * (1 + vib * np.sin(2 * np.pi * vrate * t))
    p = 2 * np.pi * np.cumsum(f) / SR
    if wavef == "tri":
        return 2 / np.pi * np.arcsin(np.sin(p))
    if wavef == "saw":
        return sum(np.sin(p * k) / k for k in range(1, 9)) * 0.55
    if wavef == "sq":
        return sum(np.sin(p * k) / k for k in (1, 3, 5, 7)) * 0.8
    return np.sin(p)


def moving(x, f0, f1, q=0.35):
    """Pásmová propust, jejíž střed se během zvuku posouvá."""
    n, out = len(x), np.zeros(len(x))
    size = 1024
    win = np.hanning(size * 2)
    for i in range(0, n, size):
        c = f0 * (f1 / f0) ** (i / n)
        seg = x[max(0, i - size):i + size]
        if len(seg) < 200:
            break
        y = filt(seg, max(30, c * (1 - q)), min(SR / 2.1, c * (1 + q)))
        w = win[-len(y):] if i < size else win[:len(y)]
        a = max(0, i - size)
        out[a:a + len(y)] += y * w
    return out


def bell(f, d=1.0, decay=5, parts=((1, 1), (2.76, 0.4), (5.4, 0.2), (8.9, 0.08))):
    t = T(d)
    return sum(a * np.sin(2 * np.pi * f * r * t) * np.exp(-t * decay * (1 + 0.5 * (r - 1))) for r, a in parts) * np.clip(t / 0.002, 0, 1)


def kalimba(f, d=1.4, decay=3.2):
    t = T(d)
    return (np.sin(2 * np.pi * f * t) + 0.35 * np.sin(2 * np.pi * 2 * f * t) * np.exp(-t * 5) + 0.18 * np.sin(2 * np.pi * 5.4 * f * t) * np.exp(-t * 22)) * np.exp(-t * decay) * np.clip(t / 0.003, 0, 1)


def mix(d, *items):
    out = np.zeros(int(d * SR))
    for at, x, *g in items:
        i = int(at * SR)
        x = x[: max(0, len(out) - i)]
        out[i:i + len(x)] += x * (g[0] if g else 1)
    return out


def room(x, amount=0.25, tail=0.35):
    """Krátký dozvuk."""
    out = np.concatenate([x, np.zeros(int(tail * SR))])
    dry = out.copy()
    for d, g in ((0.023, 0.5), (0.037, 0.42), (0.053, 0.34), (0.079, 0.26), (0.113, 0.2), (0.161, 0.14), (0.223, 0.09)):
        k = int(d * SR)
        out[k:] += dry[:-k] * g * amount * 2
    return out


def formant(f0, f1, d, vowels, rough=0.0, vib=0.02):
    """Hlas zvířátka: pilovitý tón přes dva formanty."""
    x = sweep(f0, f1, d, wavef="saw", vib=vib, vrate=7)
    if rough:
        x *= 1 - rough + rough * np.sign(np.sin(2 * np.pi * rough * 60 * T(d)))
    a, b = vowels
    return filt(x, a * 0.75, a * 1.3) + 0.6 * filt(x, b * 0.8, b * 1.25) + 0.15 * filt(x, None, 3000)


def grains(d, count, f, spread, size=0.03):
    out = np.zeros(int(d * SR))
    for _ in range(count):
        s = size * rng.uniform(0.5, 1.6)
        g = np.sin(2 * np.pi * f * 2 ** rng.uniform(-spread, spread) * T(s)) * np.hanning(len(T(s)))
        i = int(rng.uniform(0, max(0.001, d - s)) * SR)
        out[i:i + len(g)] += g * rng.uniform(0.3, 1)
    return out


def bubble(f=300, d=0.12):
    return sweep(f, f * 2.4, d, 1.4) * env(d, 0.008, 14)


def loop(x, fade=1.5):
    """Konec se prolne do začátku, aby smyčka nelupla."""
    n = int(fade * SR)
    k = np.linspace(0, 1, n)
    out = x[:-n].copy()
    out[:n] = x[:n] * np.sqrt(k) + x[-n:] * np.sqrt(1 - k)
    return out


S = {}  # jméno: (vlna, hlasitost ve hře, smyčka)


def add(name, x, volume=0.5, looped=False):
    x = filt(x, 28)
    x = x / (np.abs(x).max() + 1e-9) * 0.85
    if not looped:
        n = min(len(x), int(0.012 * SR))
        x[-n:] *= np.linspace(1, 0, n)
    S[name] = (x, volume, looped)


N = lambda k: 440 * 2 ** ((k - 69) / 12)

# ------------------------------------------------------------------ UI: dřevěné, měkké tóny
add("UiClick", sweep(620, 430, 0.07) * env(0.07, 0.001, 45) + 0.3 * filt(noise(0.07), 1500) * env(0.07, 0.001, 120), 0.4)
add("UiHover", sweep(900, 1000, 0.04) * env(0.04, 0.003, 60), 0.1)
add("UiOpen", mix(0.4, (0, moving(noise(0.3), 400, 2200) * hump(0.3), 0.5), (0.03, kalimba(N(67), 0.35, 9)), (0.1, kalimba(N(74), 0.3, 9))), 0.32)
add("UiClose", mix(0.32, (0, moving(noise(0.22), 1800, 400) * hump(0.22), 0.45), (0.01, kalimba(N(72), 0.3, 12)), (0.07, kalimba(N(65), 0.25, 12))), 0.28)
add("UiError", mix(0.3, (0, sweep(210, 190, 0.11, wavef="tri") * env(0.11, 0.004, 9)), (0.13, sweep(165, 140, 0.16, wavef="tri") * env(0.16, 0.004, 9))), 0.4)
add("UiPopup", mix(0.3, (0, bubble(420, 0.1)), (0.06, bubble(620, 0.1), 0.7)), 0.28)
add("UiBuy", room(mix(0.7, (0, filt(noise(0.05), 2500) * env(0.05, 0.001, 60), 0.6), (0.05, bell(N(88), 0.5, 9)), (0.13, bell(N(93), 0.55, 7))), 0.2), 0.42)
add("CoinTick", bell(N(95), 0.22, 18) + 0.6 * bell(N(100), 0.22, 22), 0.24)
add("CoinDrop", mix(0.4, (0, bell(2900, 0.2, 26)), (0.07, bell(3300, 0.18, 30), 0.6), (0.13, bell(3600, 0.2, 30), 0.35)), 0.3)
add("SackDrop", mix(0.55, (0, sweep(120, 60, 0.2) * env(0.2, 0.002, 16)), (0, filt(noise(0.15), None, 900) * env(0.15, 0.002, 28), 0.8), (0.03, grains(0.4, 26, 3000, 0.5, 0.05), 0.35)), 0.55)
add("LevelUp", room(mix(1.7, *[(i * 0.1, kalimba(N(k), 1.1, 3.5)) for i, k in enumerate((60, 64, 67, 72, 76))], *[(0.55, kalimba(N(k), 1.1, 2.4), 0.8) for k in (72, 76, 79, 84)], (0.5, grains(1.1, 60, 3200, 0.8, 0.06), 0.3)), 0.35, 0.6), 0.6)
add("NewMushroom", room(mix(1.3, *[(i * 0.085, bell(N(k), 0.8, 5), 0.8) for i, k in enumerate((79, 83, 86, 91))], (0.34, kalimba(N(67), 0.9, 3)), (0.3, grains(0.9, 45, 4200, 0.7, 0.05), 0.3)), 0.35, 0.5), 0.5)
add("QuestAccept", room(mix(0.7, (0, filt(noise(0.16), 900, 5000) * hump(0.16), 0.4), (0.12, kalimba(N(62), 0.5, 5)), (0.24, kalimba(N(69), 0.5, 5))), 0.25), 0.45)
add("QuestDone", room(mix(1.4, *[(a, kalimba(N(k), 0.9, 3.2)) for a, k in ((0, 67), (0.12, 67), (0.24, 74), (0.42, 71), (0.42, 79), (0.42, 83))], (0.42, grains(0.8, 40, 3600, 0.7, 0.05), 0.25)), 0.3, 0.5), 0.55)
add("ZoneEnter", room(mix(1.8, (0, kalimba(N(57), 1.6, 1.8)), (0.18, kalimba(N(64), 1.5, 2)), (0.36, kalimba(N(69), 1.4, 2.2)), (0.54, kalimba(N(73), 1.2, 2.4), 0.8)), 0.4, 0.6), 0.42)
add("Travel", room(mix(0.9, (0, moving(noise(0.8), 250, 3200) * hump(0.8, 0.7)), (0.1, grains(0.75, 50, 2600, 0.8, 0.05), 0.4)), 0.3), 0.45)
add("TalkBarkley", formant(125, 110, 0.085, (480, 1100)) * hump(0.085, 0.25), 0.3)

# ------------------------------------------------------------------ houby
squish = lambda f, d=0.2: moving(noise(d), f * 2.2, f * 0.8, 0.5) * hump(d, 0.2) + 0.8 * sweep(f, f * 0.45, d) * env(d, 0.004, 14)
add("Pick", mix(0.3, (0, sweep(260, 620, 0.09, 1.5) * env(0.09, 0.004, 18)), (0.075, filt(noise(0.03), 900, 5000) * env(0.03, 0.001, 90), 0.7), (0.09, bubble(520, 0.12), 0.8)), 0.5)
add("VoiceSquish", squish(230), 0.32)
add("VoiceLeaf", filt(noise(0.35), 2200, 8000) * hump(0.35, 0.3) * (0.55 + 0.45 * np.sin(2 * np.pi * 23 * T(0.35))), 0.2)
buzz = lambda d, f=190, w=0.09: filt(sweep(f, f * 1.03, d, wavef="saw", vib=w, vrate=5), 250, 4200) * (0.75 + 0.25 * np.sin(2 * np.pi * 27 * T(d)))
add("VoiceBuzz", buzz(0.8, 215) * hump(0.8, 0.45), 0.2)
add("VoiceIce", room(mix(0.4, *[(rng.uniform(0, 0.16), bell(rng.uniform(2400, 4600), 0.25, 20), rng.uniform(0.4, 1)) for _ in range(7)]), 0.35), 0.24)
add("VoiceBell", room(bell(1180, 0.9, 5) + 0.6 * np.roll(bell(1570, 0.9, 5), int(0.09 * SR)), 0.35, 0.5), 0.26)
add("VoiceSand", filt(noise(0.42), 1500, 6000) * hump(0.42, 0.2) + 0.2 * grains(0.42, 60, 3800, 0.6, 0.008), 0.2)
add("VoiceStone", mix(0.3, (0, bell(330, 0.12, 40, ((1, 1), (1.7, 0.7), (2.9, 0.4))) + 0.5 * filt(noise(0.12), 300, 1800) * env(0.12, 0.001, 45)), (0.13, bell(270, 0.12, 40, ((1, 1), (1.8, 0.7))), 0.7)), 0.4)
add("VoiceCrystal", room(mix(0.6, *[(i * 0.06, bell(N(k), 0.5, 6), 0.8) for i, k in enumerate((88, 92, 95, 100))]), 0.4, 0.5), 0.24)
add("VoiceSugar", mix(0.4, *[(i * 0.07, bubble(500 * 1.25 ** i, 0.09)) for i in range(4)]), 0.3)
add("VoiceMagic", room(mix(0.8, (0, grains(0.7, 55, 2500, 0.9, 0.06)), (0.02, sweep(700, 1900, 0.5) * hump(0.5, 0.6), 0.18)), 0.4, 0.4), 0.26)
add("VoiceBubble", mix(0.5, *[(a, bubble(f, 0.13), g) for a, f, g in ((0, 190, 1), (0.12, 260, 0.8), (0.2, 170, 0.9), (0.31, 330, 0.6))]), 0.36)
add("VoiceEye", sweep(520, 980, 0.13, wavef="tri", vib=0.05, vrate=38) * hump(0.13, 0.3), 0.22)
beat = lambda: mix(0.45, (0, sweep(95, 48, 0.16) * env(0.16, 0.006, 16)), (0.19, sweep(80, 42, 0.2) * env(0.2, 0.006, 14), 0.8))
add("VoiceHeart", mix(0.7, (0, beat(), 1), (0.08, kalimba(N(76), 0.55, 5), 0.25), (0.2, kalimba(N(81), 0.45, 5), 0.25)), 0.45)
flap = lambda d, r: filt(noise(d), 350, 2600) * np.clip(np.sin(2 * np.pi * r * T(d)), 0, 1) ** 2
add("VoiceFlutter", flap(0.6, 17) * hump(0.6, 0.3), 0.26)
fire = lambda d: (filt(noise(d), None, 700) * 1.2 + 0.25 * filt(noise(d), 1500, 5000)) * (0.7 + 0.3 * filt(noise(d), None, 14) * 40).clip(0.2, 1.6)
add("VoiceFire", mix(0.7, (0, fire(0.7) * hump(0.7, 0.25)), (0, grains(0.6, 22, 2600, 0.8, 0.006), 0.6)), 0.34)
add("VoiceVoid", room(sweep(190, 55, 0.8, vib=0.06, vrate=9) * hump(0.8, 0.6) + 0.3 * moving(noise(0.8), 2400, 200) * hump(0.8, 0.7), 0.5, 0.4), 0.42)
add("VoiceBoss", formant(92, 68, 0.6, (330, 760), 0.3) * hump(0.6, 0.25), 0.45)
add("AuraGood", room(mix(0.8, *[(i * 0.07, kalimba(N(k), 0.7, 4.5), 0.8) for i, k in enumerate((72, 76, 79, 84))], (0.1, grains(0.6, 25, 3600, 0.6, 0.05), 0.25)), 0.35), 0.36)
add("AuraBad", room(mix(0.7, (0, kalimba(N(63), 0.6, 5)), (0.13, kalimba(N(60), 0.6, 5)), (0.26, kalimba(N(57), 0.5, 5))), 0.3), 0.36)

# ------------------------------------------------------------------ boj
add("Hit", squish(170, 0.16) + 0.5 * filt(noise(0.16), None, 1400) * env(0.16, 0.001, 40), 0.42)
add("Crit", mix(0.35, (0, squish(200, 0.18)), (0, filt(noise(0.06), 1800) * env(0.06, 0.001, 50), 0.7), (0.03, bell(1650, 0.3, 12), 0.5)), 0.5)
add("Hurt", mix(0.3, (0, sweep(330, 150, 0.2, wavef="tri") * env(0.2, 0.003, 10)), (0, filt(noise(0.1), 300, 2000) * env(0.1, 0.001, 35), 0.8)), 0.5)
add("BossWarn", sweep(150, 330, 0.5, 1.6, "tri", 0.03, 14) * hump(0.5, 0.8), 0.32)
add("BossThrow", moving(noise(0.4), 500, 1900) * hump(0.4, 0.4), 0.42)
add("BossSlam", room(mix(0.9, (0, sweep(115, 32, 0.7) * env(0.7, 0.002, 5.5), 1.3), (0, filt(noise(0.5), None, 600) * env(0.5, 0.001, 9)), (0.02, grains(0.7, 40, 700, 1.2, 0.012), 0.4)), 0.3, 0.4), 0.8)
add("BossSplash", mix(0.5, (0, sweep(160, 70, 0.22) * env(0.22, 0.002, 14)), (0, moving(noise(0.35), 1800, 400) * env(0.35, 0.002, 11)), *[(0.1 + 0.07 * i, bubble(230 + 70 * i, 0.12), 0.5) for i in range(4)]), 0.5)
add("BossRage", room(formant(78, 120, 1.0, (420, 980), 0.45, 0.05) * hump(1.0, 0.4) + 0.4 * filt(noise(1.0), None, 500) * hump(1.0, 0.4), 0.4, 0.4), 0.7)
add("BossDown", room(mix(1.7, (0, formant(120, 45, 0.9, (380, 800), 0.4) * hump(0.9, 0.15)), (0.55, sweep(420, 70, 0.5) * hump(0.5, 0.3), 0.6), *[(0.9 + i * 0.1, bell(N(k), 0.6, 6), 0.6) for i, k in enumerate((76, 79, 83, 88))]), 0.35, 0.5), 0.65)
add("Squirrel", mix(0.45, *[(i * 0.085, sweep(1500, 2300, 0.055, wavef="tri") * hump(0.055, 0.4), 1 - 0.12 * i) for i in range(5)]), 0.26)
add("TreeShake", filt(noise(0.75), 1200, 7000) * hump(0.75, 0.2) * (0.5 + 0.5 * np.abs(np.sin(2 * np.pi * 6 * T(0.75)))), 0.36)
add("FruitLand", mix(0.25, (0, sweep(190, 85, 0.12) * env(0.12, 0.002, 26)), (0, filt(noise(0.08), 400, 3000) * env(0.08, 0.001, 55), 0.5)), 0.4)
add("SlimeUse", mix(0.6, (0, squish(300, 0.3)), (0.18, sweep(300, 900, 0.3, 1.5) * hump(0.3, 0.6), 0.45)), 0.45)

# ------------------------------------------------------------------ obchodníci: klid, uvítání, prodej
add("PorciniHello", mix(0.55, (0, formant(150, 185, 0.18, (520, 1250)) * hump(0.18)), (0.22, formant(180, 135, 0.28, (420, 950)) * hump(0.28))), 0.4)
add("PorciniMmm", formant(140, 172, 0.5, (300, 800), 0, 0.04) * hump(0.5, 0.4), 0.36)
add("PorciniPick", mix(0.14, (0, filt(noise(0.06), 900, 5000) * env(0.06, 0.002, 60), 0.7), (0.02, bubble(360, 0.09))), 0.26)
add("PorciniPlace", mix(0.14, (0, bell(240, 0.12, 45, ((1, 1), (2.1, 0.5), (3.7, 0.2)))), (0, filt(noise(0.04), 300, 2500) * env(0.04, 0.001, 90), 0.6)), 0.34)
add("PorciniChop", mix(0.12, (0, bell(420, 0.1, 60, ((1, 1), (1.9, 0.6)))), (0, filt(noise(0.05), 1200, 7000) * env(0.05, 0.001, 80), 0.9)), 0.36)
add("PorciniPlop", mix(0.3, (0, bubble(240, 0.13)), (0.09, bubble(400, 0.1), 0.6), (0, filt(noise(0.1), 800, 4000) * env(0.1, 0.002, 40), 0.3)), 0.32)
add("PorciniLid", room(bell(1250, 0.5, 10, ((1, 1), (1.62, 0.6), (2.7, 0.4), (4.1, 0.2))), 0.15), 0.26)
add("PorciniStir", mix(1.0, (0, moving(noise(0.9), 350, 900) * hump(0.9, 0.5), 0.8), *[(rng.uniform(0, 0.85), bubble(rng.uniform(180, 380), 0.11), rng.uniform(0.3, 0.8)) for _ in range(7)]), 0.24)
add("PorciniSlurp", mix(0.75, (0, moving(noise(0.45), 900, 2600, 0.3) * hump(0.45, 0.6) * (0.6 + 0.4 * np.sin(2 * np.pi * 31 * T(0.45)))), (0.52, sweep(210, 95, 0.14) * hump(0.14, 0.4), 0.9)), 0.32)
add("PorciniPolish", mix(0.7, *[(i * 0.17, sweep(1500 + 260 * (i % 2), 1750 + 260 * (i % 2), 0.12, vib=0.02, vrate=40) * hump(0.12, 0.5) + 0.5 * filt(noise(0.12), 2500, 7000) * hump(0.12, 0.5)) for i in range(4)]), 0.12)
add("PageTurn", moving(noise(0.26), 1500, 5000, 0.6) * hump(0.26, 0.5), 0.24)
add("PathStep", room(mix(0.5, (0, kalimba(N(76), 0.45, 6)), (0.07, kalimba(N(83), 0.4, 6))), 0.3), 0.3)
add("PathDone", room(mix(1.1, *[(i * 0.09, kalimba(N(k), 0.8, 3.6)) for i, k in enumerate((69, 73, 76, 81))]), 0.3), 0.45)
add("PorciniPick", mix(0.2, (0, filt(noise(0.05), 700, 3500) * env(0.05, 0.002, 60), 0.7), (0.03, bubble(380, 0.1), 0.6)), 0.26)
add("PorciniPlace", mix(0.2, (0, sweep(260, 150, 0.09) * env(0.09, 0.001, 38)), (0, bell(520, 0.12, 45, ((1, 1), (2.1, 0.5))), 0.5)), 0.36)
add("PorciniChop", mix(0.14, (0, bell(410, 0.12, 48, ((1, 1), (1.9, 0.6), (3.1, 0.4)))), (0, filt(noise(0.04), 1800, 9000) * env(0.04, 0.001, 90), 0.8)), 0.4)
add("PorciniLid", mix(0.5, (0, bell(1250, 0.45, 11, ((1, 1), (1.47, 0.7), (2.2, 0.5), (3.6, 0.2)))), (0.05, bell(1330, 0.35, 16, ((1, 1), (1.47, 0.6))), 0.4)), 0.26)
add("PorciniStir", mix(0.6, (0, moving(noise(0.55), 350, 900) * hump(0.55, 0.5)), *[(rng.uniform(0, 0.45), bubble(rng.uniform(170, 340), 0.11), 0.5) for _ in range(6)]), 0.3)
add("PorciniPlop", mix(0.25, (0, bubble(240, 0.14)), (0.06, filt(noise(0.1), 700, 3000) * env(0.1, 0.002, 40), 0.35)), 0.34)
add("PorciniSlurp", moving(noise(0.6), 700, 2600, 0.25) * hump(0.6, 0.6) * (0.6 + 0.4 * np.sin(2 * np.pi * 31 * T(0.6))), 0.3)
add("PorciniMmm", filt(sweep(165, 215, 0.5, 0.8, "saw", 0.015, 5), 120, 620) * hump(0.5, 0.35), 0.38)
add("PorciniPolish", mix(0.7, *[(i * 0.17, sweep(1300 + 120 * (i % 2), 1750, 0.12, vib=0.02, vrate=40) * hump(0.12, 0.4)) for i in range(4)]), 0.1)
add("PackNew", room(mix(1.0, (0, filt(noise(0.2), 500, 4000) * hump(0.2, 0.3), 0.5), (0.12, bell(1900, 0.3, 18), 0.5), *[(0.2 + i * 0.09, kalimba(N(k), 0.7, 4)) for i, k in enumerate((67, 71, 74, 79))]), 0.3), 0.45)
add("GuideDone", room(mix(1.1, *[(i * 0.11, kalimba(N(k), 0.9, 3.4)) for i, k in enumerate((69, 73, 76))]), 0.35), 0.42)
add("ShelbyHello", mix(0.6, (0, squish(210, 0.22), 0.7), (0.16, formant(230, 330, 0.35, (450, 1500), 0, 0.05) * hump(0.35))), 0.38)
add("BarkleyHello", mix(0.8, (0, formant(105, 88, 0.6, (400, 900), 0.15) * hump(0.6)), (0.05, bell(210, 0.2, 30, ((1, 1), (1.6, 0.6))), 0.4)), 0.42)
add("BrumboldIdle", mix(1.4, (0, filt(noise(0.55), 500, 2200) * hump(0.55, 0.4)), (0.75, filt(noise(0.5), 500, 1900) * hump(0.5, 0.4), 0.8)), 0.2)
add("BrumboldHello", mix(0.9, (0, formant(88, 125, 0.35, (380, 820), 0.35) * hump(0.35)), (0.4, formant(130, 72, 0.45, (420, 860), 0.35) * hump(0.45))), 0.5)
add("BrumboldTrade", mix(0.8, (0, bell(1900, 0.5, 9, ((1, 1), (1.5, 0.6), (2.3, 0.4)))), (0, filt(noise(0.03), 2000) * env(0.03, 0.001, 80)), (0.3, bell(2050, 0.4, 11), 0.6), (0.45, formant(110, 140, 0.25, (400, 850)) * hump(0.25), 0.7)), 0.4)
add("SahraIdle", mix(0.4, (0, bell(3100, 0.2, 22)), (0.02, moving(noise(0.2), 700, 1600) * hump(0.2), 0.25)), 0.16)
add("SahraHello", room(mix(1.3, (0, moving(noise(1.1), 400, 1700, 0.5) * hump(1.1, 0.5), 0.8), (0.75, sweep(900, 1500, 0.09, wavef="tri") * hump(0.09)), (0.88, sweep(1100, 1750, 0.12, wavef="tri") * hump(0.12))), 0.3), 0.36)
add("SahraTrade", room(mix(1.5, *[(i * 0.11, bell(2500 * 1.06 ** (i % 6), 0.3, 14), 0.7) for i in range(12)], (0, moving(noise(1.4), 700, 2200) * hump(1.4, 0.5), 0.35)), 0.3), 0.3)
add("PrismaIdle", moving(noise(0.45), 500, 2400) * hump(0.45, 0.5) + 0.2 * sweep(500, 900, 0.45) * hump(0.45, 0.5), 0.15)
add("PrismaHello", room(mix(1.2, (0, grains(0.9, 80, 3000, 1.0, 0.05) * np.linspace(1, 0.1, int(0.9 * SR))), (0, sweep(1600, 260, 0.8) * hump(0.8, 0.2), 0.3)), 0.4, 0.4), 0.36)
add("PrismaTrade", room(mix(1.3, (0, sweep(280, 800, 0.1, 1.5) * env(0.1, 0.003, 12)), (0.08, filt(noise(0.06), 900) * env(0.06, 0.001, 50), 0.8), *[(0.14 + i * 0.09, kalimba(N(k), 0.7, 4)) for i, k in enumerate((72, 76, 79, 84, 88))], (0.2, grains(0.8, 40, 3800, 0.8, 0.04), 0.3)), 0.3, 0.4), 0.42)
fly_t = T(1.8)
add("CroakFly", filt(sweep(225, 250, 1.8, wavef="saw", vib=0.1, vrate=4.6), 300, 5000) * (0.45 + 0.4 * np.sin(2 * np.pi * 0.73 * fly_t - 0.9)).clip(0.08, 1) * np.clip(fly_t / 0.2, 0, 1), 0.22)
add("CroakTongue", mix(0.75, (0, sweep(280, 1150, 0.09, 0.8) * env(0.09, 0.002, 8)), (0.08, filt(noise(0.05), 700, 5000) * env(0.05, 0.001, 55), 1.1), (0.13, sweep(900, 260, 0.13) * hump(0.13, 0.3), 0.7), (0.5, sweep(230, 95, 0.16) * hump(0.16, 0.4), 1), (0.56, bubble(150, 0.13), 0.8)), 0.48)
croak = lambda d, f: filt(sweep(f, f * 0.92, d, wavef="sq"), 180, 2200) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 34 * T(d)))) * hump(d, 0.3)
add("CroakHello", mix(1.5, (0, croak(0.38, 128)), (0.42, croak(0.42, 150)), (0.92, sweep(150, 520, 0.3, 1.3) * hump(0.3, 0.5), 0.45)), 0.5)
add("CroakTrade", mix(1.3, (0, bell(2700, 0.3, 14), 0.6), (0.6, sweep(240, 85, 0.2) * hump(0.2, 0.4)), (0.7, bubble(140, 0.15)), (0.95, croak(0.25, 118), 0.6)), 0.46)
add("CloverIdle", mix(1.6, *[(rng.uniform(0, 1.45), bubble(rng.uniform(700, 1700), 0.06), rng.uniform(0.2, 0.7)) for _ in range(46)], (0, filt(noise(1.6), 2500, 7000) * hump(1.6, 0.4), 0.22)), 0.18)
add("CloverHello", room(mix(0.8, (0, filt(noise(0.2), 2500, 8000) * hump(0.2), 0.35), (0.12, sweep(950, 1450, 0.1, wavef="tri") * hump(0.1)), (0.27, sweep(1200, 1900, 0.16, wavef="tri", vib=0.03, vrate=22) * hump(0.16))), 0.25), 0.32)
add("CloverTrade", room(mix(1.7, (0, sweep(260, 780, 0.28, 1.2) * hump(0.28, 0.4)), (1.0, sweep(300, 980, 0.32, 1.2) * hump(0.32, 0.4)), (1.1, grains(0.5, 26, 3300, 0.7, 0.05), 0.35), (0.62, sweep(180, 90, 0.1) * env(0.1, 0.002, 24), 0.6)), 0.25), 0.36)
clang = lambda f: bell(f, 0.8, 7, ((1, 1), (1.51, 0.7), (2.37, 0.6), (3.83, 0.4), (5.2, 0.25)))
add("MagnusIdle", room(mix(0.8, (0, clang(880)), (0, filt(noise(0.05), 1500) * env(0.05, 0.001, 60), 0.8), (0.03, grains(0.4, 24, 4200, 0.8, 0.006), 0.4)), 0.25), 0.34)
rock = lambda: sweep(140, 55, 0.25) * env(0.25, 0.001, 15) + filt(noise(0.25), 200, 1500) * env(0.25, 0.001, 24)
add("MagnusHello", room(mix(2.3, (0.37, rock()), (1.1, rock()), (1.83, rock(), 1.2), (1.85, fire(0.45) * hump(0.45, 0.2), 0.8)), 0.25), 0.55)
add("MagnusTrade", room(mix(1.7, (0.0, rock(), 0.6), (0.1, fire(1.5) * hump(1.5, 0.35), 1.2), (0.25, formant(70, 95, 0.8, (300, 700), 0.4) * hump(0.8), 0.6)), 0.3), 0.55)
add("NoxIdle", moving(noise(0.32), 1200, 4200, 0.6) * hump(0.32, 0.55) + 0.2 * filt(noise(0.32), 3000) * env(0.32, 0.2, 2), 0.2)
hoot = lambda f, d: (sweep(f * 0.92, f, d, 0.4) + 0.2 * sweep(f * 1.84, f * 2, d, 0.4) + 0.12 * filt(noise(d), f * 0.7, f * 2)) * hump(d, 0.35)
add("NoxHello", room(mix(1.5, (0, hoot(390, 0.2)), (0.3, hoot(390, 0.2)), (0.6, hoot(360, 0.65))), 0.4, 0.5), 0.46)
add("NoxTrade", room(mix(1.8, *[(0.1 + i * 0.32, flap(0.26, 4) * hump(0.26), 1.0) for i in range(5)], (0.2, grains(1.5, 90, 3400, 0.9, 0.06), 0.5), *[(0.3 + i * 0.13, bell(N(k), 0.6, 5), 0.35) for i, k in enumerate((84, 88, 91, 95, 100))]), 0.4, 0.4), 0.42)

# ------------------------------------------------------------------ prostředí a hudba (smyčky)
wind = lambda d, lo, hi: filt(noise(d), lo, hi) * (0.62 + 0.38 * np.sin(2 * np.pi * T(d) / 7.3 + 1) * np.sin(2 * np.pi * T(d) / 4.1))


def chirps(d, count, base, amp):
    out = np.zeros(int(d * SR))
    for _ in range(count):
        at, f, kind = rng.uniform(0, d - 1.2), base * rng.uniform(0.75, 1.35), rng.integers(3)
        g = amp * rng.uniform(0.25, 1)
        for i in range(rng.integers(2, 6)):
            s = 0.05 + 0.05 * rng.random()
            tone = sweep(f, f * (1.35, 0.7, 1.12)[kind], s, vib=0.02, vrate=30) * hump(s, 0.4)
            j = int((at + i * (0.11 + 0.03 * kind)) * SR)
            out[j:j + len(tone)] += tone * g
    return room(out, 0.5, 0.0001)[: int(d * SR)]


def crickets(d, f, rate, amp):
    t = T(d)
    return amp * np.sin(2 * np.pi * f * t) * np.clip(np.sin(2 * np.pi * rate * t), 0, 1) ** 3 * (np.sin(2 * np.pi * t / 2.3) > -0.2)


add("AmbForest", loop(wind(15.5, 180, 1100) * 0.5 + 0.12 * chirps(15.5, 15, 3000, 1) + 0.05 * filt(noise(15.5), 2500, 6000)), 0.2, True)
add("AmbWind", loop(wind(12.5, 220, 900) + 0.35 * moving(wind(12.5, 600, 1800), 900, 1000, 0.15)), 0.2, True)
add("AmbSwamp", loop(0.35 * wind(14.5, 120, 500) + crickets(14.5, 4100, 21, 0.025) + crickets(14.5, 3650, 17, 0.02) + 0.05 * mix(14.5, *[(rng.uniform(0, 13.5), croak(0.3, rng.uniform(95, 170)), rng.uniform(0.3, 1)) for _ in range(12)]) + 0.08 * mix(14.5, *[(rng.uniform(0, 14), bubble(rng.uniform(140, 330), 0.13), rng.uniform(0.3, 1)) for _ in range(22)])), 0.24, True)
add("AmbVolcano", loop(filt(noise(12.5), None, 160) * 1.6 * (0.7 + 0.3 * np.sin(2 * np.pi * T(12.5) / 5.5)) + 0.12 * fire(12.5) + 0.05 * grains(12.5, 160, 2600, 1, 0.006)), 0.28, True)
drone = sum(np.sin(2 * np.pi * N(k) * T(14.5) + p) * (0.55 + 0.45 * np.sin(2 * np.pi * T(14.5) / q + p)) for k, p, q in ((45, 0, 6.1), (52, 1, 7.7), (57, 2, 5.3), (64, 3, 8.9), (69, 4, 4.7)))
add("AmbMagic", loop(0.13 * drone + 0.05 * grains(14.5, 190, 2900, 1.0, 0.09) + 0.12 * wind(14.5, 200, 700)), 0.2, True)


def music():
    """Klidná smyčka pro kalimbu a basu: 16 taktů, 88 úderů za minutu."""
    beat_, bars = 60 / 88, 16
    d = bars * 4 * beat_
    out = np.zeros(int((d + 3) * SR))

    def put(at, x, g):
        i = int(at * SR)
        out[i:i + len(x)] += x[: len(out) - i] * g

    chords = [(48, (60, 64, 67, 71)), (45, (60, 64, 67, 69)), (41, (60, 65, 69, 72)), (43, (59, 62, 67, 71))] * 2 + [(45, (60, 64, 69, 72)), (40, (59, 64, 67, 71)), (41, (60, 65, 69, 72)), (43, (59, 62, 67, 74))] * 2
    melody = [76, None, 79, 76, 74, None, 72, None, 72, None, 76, 74, 72, None, 69, None, 72, None, 77, 76, 72, None, 74, None, 71, None, 74, None, 79, None, None, None]
    melody2 = [81, None, 79, 76, 72, None, 76, None, 79, None, 76, 74, 71, None, None, None, 77, None, 76, 72, 69, None, 72, None, 74, 76, 74, 71, 67, None, None, None]
    for bar, (bass, chord) in enumerate(chords):
        start = bar * 4 * beat_
        put(start, kalimba(N(bass), 2.4, 1.6), 0.5)
        put(start + 2.5 * beat_, kalimba(N(bass + 7), 1.6, 2.2), 0.26)
        for i, step in enumerate((0, 1, 2, 3, 2, 1, 3, 2)):
            put(start + i * beat_ / 2 + rng.uniform(0, 0.008), kalimba(N(chord[step]), 1.2, 3.8), 0.17 * (1.15 if i % 4 == 0 else 0.85))
        line = melody if bar < 8 else melody2
        if bar % 8 >= 2 or bar >= 8:
            for i in range(8):
                note = line[(bar % 4) * 8 + i]
                if note:
                    put(start + i * beat_ / 2, kalimba(N(note), 1.8, 2.3), 0.3)
        for i in range(8):
            put(start + i * beat_ / 2, filt(noise(0.05), 5000) * env(0.05, 0.004, 70), 0.035 if i % 2 else 0.018)
    out = room(out, 0.3, 0.0001)
    n = int(d * SR)
    head = out[:n].copy()
    tail = out[n:]
    head[: len(tail)] += tail  # dozvuk konce přesahuje do začátku smyčky
    return head


add("Music", music(), 0.16, True)

if __name__ == "__main__":
    gap = 0.25
    parts, at, lines = [np.zeros(int(gap * SR))], gap, []
    for name in sorted(S, key=lambda n: (S[n][2], n)):
        x, volume, looped = S[name]
        if looped:  # přesah za konec smyčky, aby drobná nepřesnost přehrávače nelupla
            x = np.concatenate([x[-int(0.05 * SR):], x, x[: int(0.1 * SR)]])
            start, stop = at + 0.05, at + len(x) / SR - 0.1
        else:
            start, stop = at, at + len(x) / SR
        lines.append(f"\t{name} = {{ Start = {start:.4f}, Stop = {stop:.4f}, Volume = {volume}{', Loop = true' if looped else ''} }},")
        block = np.concatenate([x, np.zeros(int(gap * SR))])
        parts.append(block)
        at += len(block) / SR
    data = (np.concatenate(parts) * 32000).astype(np.int16)
    with wave.open("/tmp/ShroomSounds.wav", "wb") as f:
        f.setnchannels(1), f.setsampwidth(2), f.setframerate(SR)
        f.writeframes(data.tobytes())
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", "/tmp/ShroomSounds.wav", "-c:a", "libvorbis", "-q:a", "5", os.path.join(ROOT, "assets/ShroomSounds.ogg")], check=True)
    with open(os.path.join(ROOT, "src/shared/Modules/SoundBank.luau"), "w") as f:
        f.write("-- Vygenerováno skriptem assets/source/sounds.py, neupravovat ručně.\n-- Kde v souboru ShroomSounds.ogg který zvuk začíná a končí (v sekundách) a jak je ve hře hlasitý.\nreturn {\n" + "\n".join(lines) + "\n}\n")
    print(len(S), "zvuků,", round(at, 1), "s,", round(os.path.getsize(os.path.join(ROOT, "assets/ShroomSounds.ogg")) / 1e6, 2), "MB")
