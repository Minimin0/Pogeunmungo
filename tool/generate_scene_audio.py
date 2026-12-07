"""포근문고 장면 음원과 효과음을 합성한다. 샘플링한 외부 음원은 쓰지 않는다.

모든 소리는 이 스크립트가 수식(사인파 합성, 필터링한 잡음)으로 만든 오리지널이라
별도 저작권·라이선스 제약이 없다(docs/engineering/AUDIO_LICENSES.md).
BGM은 최종 곡이 정해지기 전의 **임시 음원**이며, 같은 파일명으로 교체해도 된다.

    python3 tool/generate_scene_audio.py

결과는 결정적(고정 시드)이라 다시 실행해도 같은 파일이 나온다.
"""

import wave
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[1]
SFX = ROOT / "assets/audio/sfx"
MUSIC = ROOT / "assets/audio/music"
RATE = 22050


def write(path, signal, peak=0.8):
    path.parent.mkdir(parents=True, exist_ok=True)
    signal = np.asarray(signal, dtype=np.float64)
    top = np.max(np.abs(signal))
    if top > 0:
        signal = signal / top * peak
    data = (signal * 32767).astype("<i2")
    with wave.open(str(path), "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(data.tobytes())


def t_axis(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def noise(seconds, seed):
    return np.random.default_rng(seed).standard_normal(int(RATE * seconds))


def band(signal, low, high):
    """FFT 마스크로 low~high Hz 대역만 남긴다(순환 필터라 루프 이음매가 없다)."""
    spectrum = np.fft.rfft(signal)
    freqs = np.fft.rfftfreq(len(signal), 1 / RATE)
    mask = (freqs >= low) & (freqs <= high)
    return np.fft.irfft(spectrum * mask, n=len(signal))


def env(seconds, attack, decay_rate):
    t = t_axis(seconds)
    return np.minimum(1.0, t / attack) * np.exp(-t * decay_rate)


def thump(seconds, freq, decay):
    t = t_axis(seconds)
    sweep = freq * (1 + 0.6 * np.exp(-t * 40))
    phase = 2 * np.pi * np.cumsum(sweep) / RATE
    return np.sin(phase) * np.exp(-t * decay)


# ---------------------------------------------------------------- 효과음

def footstep():
    body = thump(0.12, 95, 38)
    tap = band(noise(0.12, 1), 250, 1100) * env(0.12, 0.002, 55)
    return body * 0.9 + tap * 0.35


def page_turn():
    n = 0.26
    t = t_axis(n)
    swoosh = band(noise(n, 2), 1200, 5200)
    shape = np.sin(np.pi * np.clip(t / n, 0, 1)) ** 2
    click = band(noise(n, 3), 2500, 6000) * env(n, 0.001, 90) * 0.5
    return swoosh * shape * 0.6 + click


def card_appear():
    n = 0.2
    rub = band(noise(n, 4), 500, 2600) * env(n, 0.012, 16)
    body = thump(n, 180, 30) * 0.5
    return rub * 0.7 + body


def shelve_book():
    n = 0.3
    t = t_axis(n)
    slide = band(noise(n, 5), 300, 1800) * np.sin(np.pi * np.clip(t / 0.18, 0, 1)) ** 2
    slide *= t < 0.18
    knock = np.roll(thump(n, 105, 24), int(RATE * 0.16))
    knock[: int(RATE * 0.16)] = 0
    return slide * 0.5 + knock


def bell(freq, seconds, decay):
    t = t_axis(seconds)
    ratios = [(1.0, 1.0), (2.76, 0.45), (5.4, 0.25), (8.93, 0.1)]
    out = np.zeros_like(t)
    for ratio, amp in ratios:
        out += amp * np.sin(2 * np.pi * freq * ratio * t) * np.exp(-t * decay * (0.6 + ratio / 3))
    return out * np.minimum(1, t / 0.004)


def door_bell():
    first = bell(1180, 1.1, 3.2)
    second = np.zeros_like(first)
    shift = int(RATE * 0.22)
    second[shift:] = bell(1480, 1.1, 3.4)[: len(first) - shift] * 0.8
    return first + second


def door_close():
    n = 0.3
    return thump(n, 80, 22) * 0.9 + band(noise(n, 6), 200, 900) * env(n, 0.002, 45) * 0.35


def lp_start():
    n = 0.9
    t = t_axis(n)
    crackle = (np.random.default_rng(7).random(len(t)) > 0.9985) * np.random.default_rng(8).standard_normal(len(t))
    crackle = band(crackle, 1500, 7000) * np.exp(-t * 3) * 4
    warm = np.sin(2 * np.pi * 196 * t) * 0.4 + np.sin(2 * np.pi * 294 * t) * 0.25
    warm *= np.minimum(1, t / 0.25) * np.exp(-t * 1.4)
    return warm + crackle * 0.5


# ------------------------------------------------------------------- BGM

NOTE = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def hz(name):
    letter, octave = name[0], int(name[-1])
    sharp = 1 if "#" in name else (-1 if "b" in name else 0)
    midi = 12 * (octave + 1) + NOTE[letter] + sharp
    return 440.0 * 2 ** ((midi - 69) / 12)


def add_circular(buf, start, sig):
    """sig를 buf의 start 위치에 더하고, 끝을 넘으면 처음으로 돌려 이어 붙인다."""
    n = len(buf)
    idx = (np.arange(len(sig)) + start) % n
    np.add.at(buf, idx, sig)


def keys(freq, seconds, soft=1.0):
    """전기 피아노 느낌: 기본음 + 약한 배음, 부드러운 어택과 느린 감쇠."""
    t = t_axis(seconds)
    tone = (
        np.sin(2 * np.pi * freq * t)
        + 0.35 * np.sin(2 * np.pi * freq * 2 * t) * np.exp(-t * 5)
        + 0.12 * np.sin(2 * np.pi * freq * 3 * t) * np.exp(-t * 7)
    )
    return tone * np.minimum(1, t / 0.012) * np.exp(-t * (1.1 * soft))


def pad(freqs, seconds):
    t = t_axis(seconds)
    out = np.zeros_like(t)
    for i, f in enumerate(freqs):
        out += np.sin(2 * np.pi * f * t + i) + 0.5 * np.sin(2 * np.pi * f * 1.004 * t)
    swell = np.sin(np.pi * np.clip(t / seconds, 0, 1)) ** 1.5
    return out * swell / max(1, len(freqs))


def bgm(total, bpm, chords, melody_steps, seed, pad_level=0.5, melody_level=0.55):
    """total초 길이의 순환 BGM. chords는 (음 목록, 박 수)의 반복, 멜로디는 (박 위치, 음) 목록."""
    buf = np.zeros(int(RATE * total))
    beat = 60.0 / bpm
    pos = 0.0
    for notes, beats in chords:
        seconds = beats * beat
        start = int(RATE * pos)
        add_circular(buf, start, pad([hz(n) for n in notes], seconds + 1.5) * pad_level)
        # 화음의 아르페지오
        for i, n in enumerate(notes):
            add_circular(buf, start + int(RATE * i * beat * 0.5), keys(hz(n), 3.2, 0.9) * 0.28)
        pos += seconds
    for at, n in melody_steps:
        add_circular(buf, int(RATE * at * beat), keys(hz(n), 3.6, 0.8) * melody_level * 0.5)
    # 아주 약한 공기감(순환 필터라 이음매 없음)
    buf += band(noise(total, seed), 400, 2200) * 0.01
    return buf


def shop_bgm():
    chords = [
        (["C3", "G3", "E4", "B4"], 8),
        (["A2", "E3", "C4", "G4"], 8),
        (["F2", "C3", "A3", "E4"], 8),
        (["G2", "D3", "B3", "F4"], 8),
    ]
    melody = [(0.0, "E5"), (3.0, "G5"), (6.5, "D5"), (8.0, "C5"), (12.0, "E5"), (14.5, "D5"),
              (16.0, "C5"), (19.0, "A4"), (22.0, "E5"), (24.0, "D5"), (27.0, "B4"), (30.0, "G4")]
    return bgm(32 * 60 / 60, 60, chords, melody, 11)


def librarian_bgm():
    chords = [
        (["D3", "A3", "F4", "C5"], 8),
        (["Bb2", "F3", "D4", "A4"], 8),
        (["G2", "D3", "Bb3", "F4"], 8),
        (["A2", "E3", "C4", "G4"], 8),
    ]
    melody = [(2.0, "A4"), (6.0, "F4"), (10.0, "D5"), (14.0, "C5"), (18.0, "Bb4"), (22.0, "G4"), (26.0, "E5"), (30.0, "A4")]
    return bgm(32 * 60 / 52, 52, chords, melody, 12, pad_level=0.6, melody_level=0.45)


def rest_music():
    chords = [
        (["F2", "C3", "A3", "E4"], 8),
        (["Eb2", "Bb2", "G3", "D4"], 8),
        (["Db2", "Ab2", "F3", "C4"], 8),
        (["C2", "G2", "E3", "B3"], 8),
    ]
    melody = [(4.0, "C5"), (9.0, "Ab4"), (14.0, "F4"), (20.0, "G4"), (25.0, "Eb5"), (30.0, "C5")]
    return bgm(32 * 60 / 44, 44, chords, melody, 13, pad_level=0.75, melody_level=0.35)


def rest_nature():
    n = 40.0
    base = noise(n, 21)
    rain = band(base, 800, 6500) * 0.5 + band(noise(n, 22), 150, 700) * 0.25
    drops = np.zeros(int(RATE * n))
    rng = np.random.default_rng(23)
    for pos in rng.integers(0, len(drops), size=260):
        length = int(RATE * 0.03)
        tt = np.arange(length) / RATE
        tick = np.sin(2 * np.pi * rng.uniform(1800, 4200) * tt) * np.exp(-tt * 180) * rng.uniform(0.2, 0.6)
        add_circular(drops, int(pos), tick)
    slow = 0.85 + 0.15 * np.sin(2 * np.pi * np.arange(len(drops)) / RATE / n * 3)
    return (rain + drops * 0.35) * slow


# ------------------------------------------------- 나만의 방 LP·자연 소리

# (파일 번호, 템포, 코드 진행, 멜로디, 시드). 한 곡은 24박 x 4 = 비슷한 길이의 순환 곡이다.
LPS = [
    (1, 46, [(["Eb3", "Bb3", "G4", "D5"], 8), (["Ab2", "Eb3", "C4", "G4"], 8), (["Bb2", "F3", "D4", "A4"], 8)],
     [(2.0, "G5"), (7.0, "Bb4"), (11.0, "Eb5"), (17.0, "D5"), (21.0, "Bb4")], 31),
    (2, 58, [(["G3", "D4", "B4", "F#5"], 8), (["C3", "G3", "E4", "B4"], 8), (["D3", "A3", "F#4", "C5"], 8)],
     [(1.0, "B4"), (5.0, "D5"), (9.0, "G5"), (13.0, "F#5"), (19.0, "D5"), (23.0, "B4")], 32),
    (3, 40, [(["C3", "G3", "E4", "B4"], 8), (["F2", "C3", "A3", "E4"], 8), (["G2", "D3", "B3", "F4"], 8)],
     [(3.0, "E5"), (8.0, "C5"), (13.0, "G4"), (18.0, "A4"), (22.0, "E5")], 33),
    (4, 62, [(["A2", "E3", "C4", "G4"], 8), (["D3", "A3", "F4", "C5"], 8), (["E3", "B3", "G#4", "D5"], 8)],
     [(0.0, "A4"), (4.0, "C5"), (8.0, "E5"), (12.0, "D5"), (16.0, "C5"), (20.0, "B4")], 34),
    (5, 50, [(["Db3", "Ab3", "F4", "C5"], 8), (["Gb2", "Db3", "Bb3", "F4"], 8), (["Ab2", "Eb3", "C4", "G4"], 8)],
     [(2.0, "F5"), (6.0, "Db5"), (12.0, "Ab4"), (18.0, "C5"), (22.0, "F5")], 35),
    (6, 54, [(["B2", "F#3", "D#4", "A#4"], 8), (["E3", "B3", "G#4", "D#5"], 8), (["F#2", "C#3", "A#3", "E4"], 8)],
     [(1.0, "F#5"), (7.0, "D#5"), (10.0, "B4"), (16.0, "G#4"), (21.0, "D#5")], 36),
]


def lp(number):
    _, bpm, chords, melody, seed = next(x for x in LPS if x[0] == number)
    total = 24 * 60 / bpm
    return bgm(total, bpm, chords, melody, seed, pad_level=0.7, melody_level=0.4)


def nature_bird():
    n = 24.0
    air = band(noise(n, 41), 300, 1500) * 0.06
    buf = np.zeros(int(RATE * n))
    rng = np.random.default_rng(42)
    for pos in rng.integers(0, len(buf), size=70):
        base = rng.uniform(2200, 4200)
        for k in range(int(rng.integers(2, 5))):
            length = int(RATE * 0.11)
            tt = np.arange(length) / RATE
            sweep = base * (1 + 0.25 * np.sin(2 * np.pi * 9 * tt + k)) * (1 + 0.5 * tt)
            chirp = np.sin(2 * np.pi * np.cumsum(sweep) / RATE) * np.sin(np.pi * tt / 0.11) ** 2
            add_circular(buf, int(pos) + k * int(RATE * 0.14), chirp * rng.uniform(0.25, 0.6))
    # 새소리는 드문드문해서 평균 음량이 낮다. 가볍게 눌러 다른 자연음과 비슷하게 맞춘다.
    return np.tanh((buf + air) * 1.4)


def nature_wind():
    n = 24.0
    base = band(noise(n, 43), 120, 900)
    t = t_axis(n)
    gust = 0.55 + 0.45 * np.sin(2 * np.pi * t / n * 3 + 1) * np.sin(2 * np.pi * t / n * 5)
    return base * gust + band(noise(n, 44), 900, 2500) * 0.12 * gust


def nature_stream():
    n = 24.0
    t = t_axis(n)
    flow = band(noise(n, 45), 900, 4800)
    bubble = band(noise(n, 46), 300, 1400) * (0.5 + 0.5 * np.sin(2 * np.pi * t * 7.3))
    return flow * 0.6 + bubble * 0.3


if __name__ == "__main__":
    write(SFX / "footstep.wav", footstep(), 0.55)
    write(SFX / "page_turn.wav", page_turn(), 0.6)
    write(SFX / "card_appear.wav", card_appear(), 0.6)
    write(SFX / "shelve_book.wav", shelve_book(), 0.65)
    write(SFX / "door_bell.wav", door_bell(), 0.6)
    write(SFX / "door_close.wav", door_close(), 0.65)
    write(SFX / "lp_start.wav", lp_start(), 0.6)
    write(MUSIC / "shop_bgm.wav", shop_bgm(), 0.32)
    write(MUSIC / "librarian_bgm.wav", librarian_bgm(), 0.30)
    write(MUSIC / "rest_music.wav", rest_music(), 0.30)
    write(MUSIC / "rest_nature.wav", rest_nature(), 0.35)
    for number in range(1, 7):
        write(MUSIC / f"lp_{number:02d}.wav", lp(number), 0.30)
    write(MUSIC / "nature_bird.wav", nature_bird(), 0.35)
    write(MUSIC / "nature_wind.wav", nature_wind(), 0.35)
    write(MUSIC / "nature_stream.wav", nature_stream(), 0.35)
    print("done")
