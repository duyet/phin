#!/usr/bin/env python3
"""Makes every sound in the game from maths. No recordings are used.

Usage: python3 tools/make_sounds.py   (needs numpy)
Writes 16-bit mono WAV files to App/Resources/Sounds.
"""
import pathlib
import wave

import numpy as np

RATE = 32000
OUT = pathlib.Path(__file__).resolve().parent.parent / "App/Resources/Sounds"
rng = np.random.default_rng(7)


def seconds(length):
    return np.arange(int(RATE * length)) / RATE


def tone(length, f0, f1, volume, decay, glide=0.06, attack=0.004):
    """A decaying sine that slides from f0 to f1."""
    t = seconds(length)
    freq = f0 * (f1 / f0) ** np.clip(t / glide, 0, 1)
    phase = 2 * np.pi * np.cumsum(freq) / RATE
    return volume * np.sin(phase) * np.exp(-6 * t / decay) * np.clip(t / attack, 0, 1)


def band(noise, low, high):
    """Keeps the part of a looping signal between two frequencies, with soft edges."""
    spectrum = np.fft.rfft(noise)
    freq = np.fft.rfftfreq(len(noise), 1 / RATE)
    shape = 1 / (1 + (low / np.maximum(freq, 1)) ** 4) / (1 + (freq / high) ** 4)
    return np.fft.irfft(spectrum * shape, len(noise))


def noise(length):
    return rng.standard_normal(int(RATE * length))


def tick(length, centre, volume, decay):
    t = seconds(length)
    return volume * band(noise(length), centre * 0.7, centre * 1.4) * np.exp(-6 * t / decay)


def later(sound, delay, total):
    out = np.zeros(int(RATE * total))
    start = int(RATE * delay)
    part = sound[: len(out) - start]
    out[start : start + len(part)] = part
    return out


def room(dry, amount=0.25, length=0.9):
    """A small soft room."""
    t = seconds(length)
    tail = band(noise(length), 150, 3500) * np.exp(-7 * t / length)
    tail /= np.sqrt(np.sum(tail**2))
    wet = np.convolve(dry, tail)[: len(dry) + int(RATE * length * 0.7)]
    out = np.zeros(len(wet))
    out[: len(dry)] = dry
    return out + wet * amount


def save(name, sound, peak=0.8, loop=False):
    sound = np.asarray(sound, dtype=float)
    if not loop:
        fade = int(RATE * 0.02)
        sound[-fade:] *= np.linspace(1, 0, fade)
    sound = sound / np.max(np.abs(sound)) * peak
    data = (sound * 32767).astype("<i2").tobytes()
    with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(data)


def drops():
    for i, f in enumerate([466, 523, 587, 698, 784, 880], 1):
        s = tone(0.4, f, f * 1.42, 0.8, 0.22, 0.055)
        s += tone(0.4, f / 2, f * 0.62, 0.4, 0.15, 0.05)
        s += later(tone(0.2, f * 1.9, f * 2.5, 0.12, 0.1, 0.04), 0.07, 0.4)
        s += later(tick(0.05, 2600, 0.08, 0.03), 0, 0.4)
        save(f"drop{i}", room(s, 0.35), 0.7)
    for i, f in enumerate([420, 610, 830], 1):
        save(f"bubble{i}", tone(0.14, f, f * 1.7, 1, 0.09, 0.05), 0.6)


def metal(name, pitch, bounce):
    partials = [(1180, 0.5), (1873, 0.36), (2790, 0.26), (3911, 0.16), (5230, 0.1)]
    total = 0.9
    s = np.zeros(int(RATE * total))
    for delay, level in [(0, 1), (0.095, bounce)]:
        for i, (f, decay) in enumerate(partials):
            s += later(tone(total, f * pitch, f * pitch * 0.998, level / (1 + i * 0.7), decay, attack=0.001), delay, total)
        s += later(tick(0.1, 3400, level * 0.5, 0.04), delay, total)
    save(name, room(s, 0.2), 0.6)


def chime(name, notes, gap, peak):
    total = gap * len(notes) + 1.3
    s = np.zeros(int(RATE * total))
    for i, f in enumerate(notes):
        s += later(tone(1.3, f, f, 1, 1.3) + tone(1.3, f * 2, f * 2, 0.22, 0.7), i * gap, total)
    save(name, room(s, 0.4), peak)


def small_things():
    s = np.zeros(int(RATE * 0.5))
    for delay, f in [(0, 2350), (0.045, 2900), (0.11, 2100)]:
        s += later(tone(0.3, f, f * 0.99, 0.8, 0.12, attack=0.001) + tone(0.3, f * 1.51, f * 1.5, 0.4, 0.07, attack=0.001), delay, 0.5)
        s += later(tick(0.05, 5200, 0.25, 0.02), delay, 0.5)
    save("ice", room(s, 0.2), 0.6)
    save("plop", room(tone(0.3, 240, 420, 1, 0.2, 0.09) + tone(0.3, 130, 180, 0.6, 0.16, 0.08), 0.3), 0.7)
    save("grain", tick(0.09, 3000, 1, 0.05), 0.5)


def loops():
    length = 4
    t = seconds(length)
    # Every wobble below fits a whole number of times into the loop, so the ends meet.
    water = band(noise(length), 280, 620) + 0.5 * band(noise(length), 850, 1300) + 0.10 * band(noise(length), 4000, 9000)
    water /= np.std(water)
    save("water", water * (1 + 0.14 * np.sin(2 * np.pi * 9 * t / 4) + 0.1 * np.sin(2 * np.pi * 23 * t / 4)), 0.7, loop=True)

    grains = noise(length) * (rng.random(int(RATE * length)) > 0.985)
    save("coffee", band(grains, 1800, 6500), 0.7, loop=True)

    cream = band(noise(length), 120, 380)
    save("cream", cream / np.std(cream) * (1 + 0.25 * np.sin(2 * np.pi * 7 * t / 4)), 0.6, loop=True)

    # Spoon against glass, twice a second, over a soft swirl.
    stir = 0.10 * band(noise(length), 300, 900) / 0.2
    for i in range(8):
        f = [2093, 2349, 2217, 2489][i % 4]
        clink = tone(0.35, f, f, 0.8, 0.16, attack=0.001) + tone(0.35, f * 2.4, f * 2.4, 0.25, 0.08, attack=0.001)
        stir += later(clink, i * 0.5 + 0.05, length)
    save("stir", stir, 0.6, loop=True)

    # A quiet street in the morning: air, and a bird now and then.
    length = 16
    t = seconds(length)
    air = band(noise(length), 60, 260)
    street = air / np.std(air) * 0.12 * (1 + 0.3 * np.sin(2 * np.pi * t / 16))
    for start, f in [(1.5, 3100), (5.8, 2750), (6.6, 2900), (11.2, 3350), (13.4, 2650)]:
        for k in range(int(rng.integers(2, 5))):
            pitch = f * rng.uniform(0.95, 1.05)
            street += later(tone(0.12, pitch, pitch * 1.22, 0.10, 0.1, 0.06, 0.01), start + k * 0.13, length)
    save("street", street, 0.45, loop=True)


def results():
    """One bell for each star, a flourish for a new drink, and a tap on paper."""
    for i, f in enumerate([698, 932, 1175], 1):
        save(f"star{i}", room(tone(0.9, f, f, 1, 0.8, attack=0.002) + tone(0.9, f * 2.76, f * 2.76, 0.2, 0.25, attack=0.001), 0.35), 0.5)
    chime("unlock", [587, 784, 932, 1175, 1397], 0.075, 0.5)
    save("tap", tick(0.08, 900, 1, 0.03) + tone(0.08, 190, 150, 0.5, 0.05, attack=0.001), 0.4)


def pluck(f, length, bright):
    """A plucked string: a burst of noise that goes round a loop and softens each time."""
    period = RATE / f
    n = int(period)
    burst = rng.uniform(-1, 1, n)
    for _ in range(int(4 - 3 * bright)):
        burst = (burst + np.roll(burst, 1)) / 2
    burst -= burst.mean()
    keep = 0.001 ** (1 / (f * length))
    rows = [burst]
    for _ in range(int(RATE * length / n)):
        rows.append(keep * (0.5 * rows[-1] + 0.5 * np.roll(rows[-1], 1)))
    string = np.concatenate(rows)
    # The loop is a whole number of samples long; play it at the speed that is in tune.
    at = np.arange(int(RATE * length)) * (n + 0.5) / period
    return np.interp(at, np.arange(len(string)), string) * np.clip(seconds(length) / 0.002, 0, 1)


def notes():
    """The tune played by caught drops: one plucked string for each note."""
    for i, f in enumerate([466, 523, 587, 698, 784, 932], 1):
        save(f"note{i}", room(pluck(f, 1.1, 0.9), 0.35), 0.6)


def music():
    """A slow tune for plucked strings on five notes: G, B flat, C, D and F.

    The drops, the stars and "served" use the same notes, so nothing clashes. Every
    sound wraps from the end of the file to its start, so the loop has no seam.
    """
    beat = 0.8
    beats = 64
    size = int(RATE * beat * beats)
    out = np.zeros(size)

    def put(sound, when, level):
        start = int(RATE * beat * when)
        np.add.at(out, (start + np.arange(len(sound))) % size, sound * level)

    def pitch(note):
        return 440 * 2 ** ((note - 69) / 12)

    # Eight bars of two lines each: (beat, note, level). The gaps are part of the tune.
    tune = [
        (0, 74, 1), (1.5, 77, 0.8), (2, 79, 0.9), (4.5, 77, 0.6), (5, 74, 0.8),
        (8, 72, 0.9), (9.5, 74, 0.7), (10, 70, 0.9), (13, 67, 0.7),
        (16, 70, 1), (17, 72, 0.7), (18, 74, 0.9), (20.5, 77, 0.7), (21, 74, 0.8),
        (24, 72, 0.9), (26, 67, 0.8), (29, 70, 0.6), (30, 72, 0.6),
        (32, 79, 1), (33.5, 82, 0.8), (34, 79, 0.8), (36.5, 77, 0.7), (37, 74, 0.8),
        (40, 77, 0.9), (41.5, 74, 0.7), (42, 72, 0.9), (45, 74, 0.6),
        (48, 70, 0.9), (49, 72, 0.7), (50, 74, 0.8), (51, 72, 0.6), (52, 70, 0.8),
        (56, 67, 0.9), (58, 70, 0.6), (59, 72, 0.5),
    ]
    for when, note, level in tune:
        put(pluck(pitch(note), 2.6, 0.7), when + rng.uniform(-0.015, 0.015), 0.5 * level)
    # Low strings, one chord for every two bars.
    chords = [(43, 58, 62), (39, 55, 58), (46, 58, 65), (41, 57, 60), (43, 58, 62), (39, 58, 67), (36, 55, 63), (43, 55, 62)]
    for i, chord in enumerate(chords):
        put(pluck(pitch(chord[0]), 5, 0), i * 8, 0.55)
        put(pluck(pitch(chord[0] + 12), 3, 0), i * 8 + 5, 0.25)
        for k, note in enumerate(chord[1:]):
            put(pluck(pitch(note), 3.5, 0.3), i * 8 + 2 + k, 0.25)
            put(pluck(pitch(note), 3.5, 0.3), i * 8 + 6 + k * 0.5, 0.18)
        # A soft breath under each chord.
        length = beat * 9
        t = seconds(length)
        swell = np.sin(np.pi * t / length) ** 2
        for note in chord:
            f = pitch(note + 12 if note < 48 else note)
            put(swell * (np.sin(2 * np.pi * f * 0.999 * t) + np.sin(2 * np.pi * f * 1.001 * t)), i * 8, 0.022)

    # A larger room than the other sounds have. It wraps round as well.
    t = seconds(2.4)
    tail = band(noise(2.4), 180, 2600) * np.exp(-5 * t / 2.4)
    tail /= np.sqrt(np.sum(tail**2))
    wet = np.fft.irfft(np.fft.rfft(out) * np.fft.rfft(tail, size), size)
    save("music", band(out, 45, 6000) + 0.35 * wet, 0.7, loop=True)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    drops()
    metal("metal", 1.0, 0.45)
    metal("metal-soft", 0.92, 0.0)
    chime("reached", [784, 1175], 0.09, 0.5)
    chime("served", [466, 587, 698, 932], 0.16, 0.6)
    small_things()
    loops()
    results()
    music()
    notes()
    print("\n".join(sorted(p.name for p in OUT.glob("*.wav"))))
