"""Generate original short UI tones; no sampled or third-party audio."""

import math
import struct
import wave
from pathlib import Path


OUT = Path(__file__).resolve().parents[1] / "assets/audio/sfx"
OUT.mkdir(parents=True, exist_ok=True)
RATE = 22050


def write(name, notes, length=0.16):
    frames = bytearray()
    count = int(RATE * length)
    for index in range(count):
        t = index / RATE
        attack = min(1.0, t / 0.012)
        decay = (1.0 - index / count) ** 2
        tone = sum(math.sin(2 * math.pi * frequency * t) for frequency in notes)
        sample = int(10000 * attack * decay * tone / len(notes))
        frames.extend(struct.pack("<h", sample))
    with wave.open(str(OUT / name), "wb") as output:
        output.setnchannels(1)
        output.setsampwidth(2)
        output.setframerate(RATE)
        output.writeframes(frames)


write("mongle_speech.wav", [510, 765], 0.09)
write("door_bell.wav", [660, 990], 0.28)
write("card_appear.wav", [440, 660], 0.13)
write("page_turn.wav", [390, 520], 0.08)
write("lp_start.wav", [330, 495], 0.18)
write("door_close.wav", [330, 220], 0.16)
