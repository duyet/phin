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


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    drops()
    metal("metal", 1.0, 0.45)
    metal("metal-soft", 0.92, 0.0)
    chime("reached", [784, 1175], 0.09, 0.5)
    chime("served", [523, 659, 784, 1047], 0.16, 0.6)
    small_things()
    loops()
    print("\n".join(sorted(p.name for p in OUT.glob("*.wav"))))
