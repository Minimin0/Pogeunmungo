"""Generate deterministic, royalty-free synthetic POC sounds with stdlib only."""

import math
import random
import struct
import wave
from pathlib import Path


RATE = 22050
DEST = Path("assets/poc/audio")
DEST.mkdir(parents=True, exist_ok=True)
noise = random.Random(2407)


def save(name, seconds, sample):
    count = int(RATE * seconds)
    path = DEST / name
    with wave.open(str(path), "wb") as sound:
        sound.setnchannels(1)
        sound.setsampwidth(2)
        sound.setframerate(RATE)
        sound.writeframes(
            b"".join(
                struct.pack("<h", int(18000 * max(-1, min(1, sample(i / RATE, seconds)))))
                for i in range(count)
            )
        )
    with wave.open(str(path)) as sound:
        assert sound.getnframes() == count
        assert sound.getframerate() == RATE


def edge(t, duration):
    return min(1.0, t / 0.05, (duration - t) / 0.05)


def music(t, duration):
    chord = sum(math.sin(2 * math.pi * frequency * t) for frequency in (220, 277.18, 329.63))
    return 0.12 * edge(t, duration) * chord


low_pass = 0.0


def nature(t, duration):
    global low_pass
    low_pass = 0.92 * low_pass + 0.08 * noise.uniform(-1, 1)
    swell = 0.7 + 0.3 * math.sin(2 * math.pi * 0.5 * t)
    return 0.5 * edge(t, duration) * swell * low_pass


def speech(t, duration):
    return 0.22 * math.sin(math.pi * t / duration) * math.sin(2 * math.pi * (540 * t + 400 * t * t))


def page(t, duration):
    texture = noise.uniform(-1, 1)
    return 0.13 * math.sin(math.pi * t / duration) * texture


save("music.wav", 2.0, music)
save("nature.wav", 2.0, nature)
save("speech.wav", 0.09, speech)
save("page.wav", 0.32, page)
print("Generated 4 synthetic POC WAV files")
