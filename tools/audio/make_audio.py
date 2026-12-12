"""Tạo nhạc nền và tiếng động cho Tiệm May Mèo bằng code (không dùng mẫu âm thanh nào tải về).

Chạy:  python3 tools/audio/make_audio.py
Cần:   numpy, ffmpeg (để nén ra .ogg)
Kết quả nằm trong assets/audio/. Tất cả là âm thanh tự tổng hợp, thuộc dự án.
"""
import os
import subprocess
import tempfile
import wave

import numpy as np

RATE = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio")
rng = np.random.default_rng(7)

NOTE = {n: i for i, n in enumerate(["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"])}


def freq(name: str) -> float:
    """'A4' -> 440 Hz."""
    n, octv = name[:-1], int(name[-1])
    midi = 12 * (octv + 1) + NOTE[n]
    return 440.0 * 2 ** ((midi - 69) / 12)


def env(n: int, attack: float, decay: float) -> np.ndarray:
    t = np.arange(n) / RATE
    a = np.clip(t / max(attack, 1e-4), 0, 1)
    return a * np.exp(-t * decay)


def pluck(f: float, dur: float, bright: float = 0.5) -> np.ndarray:
    """Đàn gảy (Karplus-Strong) nghe như đàn tranh / guitar nhỏ."""
    n = int(dur * RATE)
    period = max(2, int(RATE / f))
    buf = rng.uniform(-1, 1, period)
    out = np.empty(n)
    blend = 0.5 + 0.49 * bright
    for i in range(n):
        out[i] = buf[i % period]
        nxt = buf[(i + 1) % period]
        buf[i % period] = 0.996 * (blend * buf[i % period] + (1 - blend) * nxt)
    return out * env(n, 0.002, 1.2)


def sine(f: float, dur: float, attack=0.01, decay=3.0, harm=(1.0,)) -> np.ndarray:
    n = int(dur * RATE)
    t = np.arange(n) / RATE
    s = sum(a * np.sin(2 * np.pi * f * (k + 1) * t) for k, a in enumerate(harm))
    return s * env(n, attack, decay)


def pad(freqs, dur: float) -> np.ndarray:
    n = int(dur * RATE)
    t = np.arange(n) / RATE
    s = np.zeros(n)
    for f in freqs:
        s += np.sin(2 * np.pi * f * t + 0.3 * np.sin(2 * np.pi * 0.5 * t)) * 0.6
        s += np.sin(2 * np.pi * f * 2.003 * t) * 0.15
    a = np.clip(t / 0.4, 0, 1) * np.clip((dur - t) / 0.4, 0, 1)
    return s * a / max(1, len(freqs))


def noise(dur: float, decay: float) -> np.ndarray:
    n = int(dur * RATE)
    return rng.uniform(-1, 1, n) * env(n, 0.001, decay)


def add(buf: np.ndarray, sig: np.ndarray, at: float, vol: float) -> None:
    i = int(at * RATE)
    if i >= len(buf):
        return
    j = min(len(buf), i + len(sig))
    buf[i:j] += sig[: j - i] * vol


def save_ogg(name: str, sig: np.ndarray, quality: int = 4) -> None:
    sig = sig / max(1e-6, np.max(np.abs(sig))) * 0.89
    pcm = (sig * 32767).astype(np.int16)
    os.makedirs(OUT, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, name + ".wav")
        with wave.open(wav, "wb") as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes(pcm.tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", str(quality),
                        os.path.join(OUT, name + ".ogg")], check=True)
    print("đã tạo", name + ".ogg", f"{len(sig) / RATE:.1f}s")


def song(melody, chords, bpm: float, swing: float = 0.0, festive: bool = False) -> np.ndarray:
    """melody: danh sách (nốt hoặc None, số phách). chords: một hợp âm mỗi ô nhịp (4 phách)."""
    beat = 60.0 / bpm
    bars = len(chords)
    total = bars * 4 * beat
    buf = np.zeros(int((total + 3) * RATE))
    # Hợp âm nền + bass + tiếng lắc nhẹ
    for b, ch in enumerate(chords):
        t0 = b * 4 * beat
        add(buf, pad([freq(n) for n in ch], 4 * beat + 0.4), t0, 0.22)
        root = freq(ch[0]) / 2
        for k, off in enumerate([0, 2] if not festive else [0, 1.5, 2, 3.5]):
            add(buf, sine(root, beat * 1.4, 0.005, 4.0, (1.0, 0.35, 0.12)), t0 + off * beat, 0.42 if k % 2 == 0 else 0.3)
        for k in range(8):
            t = t0 + k * beat / 2 + (swing * beat / 2 if k % 2 else 0)
            add(buf, noise(0.06, 70.0), t, 0.05 if k % 2 else 0.035)
        if festive:
            add(buf, sine(1800, 0.25, 0.001, 18.0, (1.0, 0.5, 0.3)), t0 + 2 * beat, 0.12)  # tiếng chũm chọe nhỏ
    # Giai điệu
    t = 0.0
    for note, beats in melody:
        if note:
            add(buf, pluck(freq(note), beats * beat + 0.6, 0.6), t, 0.55)
            add(buf, sine(freq(note) * 2, beats * beat, 0.01, 5.0), t, 0.05)
        t += beats * beat
    # Nối đuôi vào đầu để lặp không bị hụt
    n = int(total * RATE)
    tail = buf[n:]
    loop = buf[:n].copy()
    loop[: len(tail)] += tail
    return loop


def music_main() -> np.ndarray:
    # Ngũ cung Đô (C D E G A), nhẹ nhàng, 88 nhịp/phút
    A = [("E5", 1), ("G5", 1), ("A5", 1.5), ("G5", 0.5), ("E5", 1), ("D5", 1), ("C5", 2),
         ("D5", 1), ("E5", 1), ("G5", 1), ("E5", 1), ("D5", 3), (None, 1)]
    B = [("A4", 1), ("C5", 1), ("D5", 1.5), ("E5", 0.5), ("G5", 1), ("E5", 1), ("D5", 2),
         ("C5", 1), ("D5", 1), ("E5", 1), ("D5", 1), ("C5", 3), (None, 1)]
    C = [("G5", 1.5), ("A5", 0.5), ("C6", 1), ("A5", 1), ("G5", 1), ("E5", 1), ("G5", 2),
         ("A5", 1), ("G5", 1), ("E5", 1), ("D5", 1), ("E5", 3), (None, 1)]
    melody = A + B + C + B
    chords = [["C4", "E4", "G4"], ["A3", "C4", "E4"], ["F3", "A3", "C4"], ["G3", "B3", "D4"],
              ["A3", "C4", "E4"], ["F3", "A3", "C4"], ["D4", "F4", "A4"], ["G3", "B3", "D4"],
              ["F3", "A3", "C4"], ["C4", "E4", "G4"], ["F3", "A3", "C4"], ["G3", "B3", "D4"],
              ["A3", "C4", "E4"], ["F3", "A3", "C4"], ["G3", "B3", "D4"], ["C4", "E4", "G4"]]
    return song(melody, chords, 88, swing=0.15)


def music_tet() -> np.ndarray:
    # Vui hơn cho dịp Tết, 112 nhịp/phút
    A = [("C5", 0.5), ("D5", 0.5), ("E5", 1), ("G5", 1), ("E5", 0.5), ("G5", 0.5), ("A5", 2), ("G5", 1), ("E5", 1),
         ("D5", 1), ("E5", 0.5), ("D5", 0.5), ("C5", 2), ("E5", 1), ("G5", 1), ("C5", 2)]
    B = [("A5", 0.5), ("G5", 0.5), ("E5", 1), ("G5", 1), ("A5", 1), ("C6", 2), ("A5", 1), ("G5", 1),
         ("E5", 1), ("D5", 1), ("C5", 2), ("D5", 1), ("E5", 1), ("C5", 2)]
    melody = A + B + A + B
    chords = [["C4", "E4", "G4"], ["F3", "A3", "C4"], ["G3", "B3", "D4"], ["C4", "E4", "G4"],
              ["F3", "A3", "C4"], ["C4", "E4", "G4"], ["G3", "B3", "D4"], ["C4", "E4", "G4"]] * 2
    return song(melody, chords, 112, festive=True)


def bell_tone(f: float, dur: float, decay: float) -> np.ndarray:
    return sine(f, dur, 0.001, decay, (1.0, 0.0, 0.45, 0.0, 0.25, 0.0, 0.1))


def sfx() -> dict:
    s = {}
    click = sine(900, 0.07, 0.001, 60.0, (1.0, 0.3))
    add(click, noise(0.02, 300.0), 0, 0.2)
    s["click"] = click
    ting = bell_tone(1568, 0.6, 7.0)
    add(ting, bell_tone(2093, 0.5, 8.0), 0.05, 1.0)
    s["ting"] = ting
    oops = np.zeros(int(0.5 * RATE))
    for i, f in enumerate([440, 370, 311]):
        add(oops, sine(f, 0.18, 0.005, 8.0, (1.0, 0.5, 0.3)), i * 0.12, 0.6)
    s["oops"] = oops
    star = np.zeros(int(0.7 * RATE))
    for i, n in enumerate(["C6", "E6", "G6", "C7"]):
        add(star, bell_tone(freq(n), 0.4, 10.0), i * 0.06, 0.5)
    s["star"] = star
    coin = np.zeros(int(0.45 * RATE))
    add(coin, sine(1319, 0.1, 0.001, 20.0, (1.0, 0.3)), 0, 0.6)
    add(coin, sine(1976, 0.35, 0.001, 9.0, (1.0, 0.3)), 0.07, 0.6)
    s["coin"] = coin
    bell = np.zeros(int(1.2 * RATE))
    for i in range(3):
        add(bell, bell_tone(1760, 0.9, 5.0) + bell_tone(2349, 0.9, 6.0) * 0.5, i * 0.09, 0.4)
    s["bell"] = bell
    conf = noise(0.6, 6.0) * 0.25
    for i in range(10):
        add(conf, bell_tone(rng.uniform(1500, 3500), 0.3, 14.0), rng.uniform(0, 0.4), 0.25)
    s["confetti"] = conf
    # Máy may: tiếng lách cách đều 14 lần/giây + tiếng mô tơ, lặp khít 1 giây
    sew = np.zeros(RATE)
    t = np.arange(RATE) / RATE
    sew += np.sin(2 * np.pi * 110 * t) * 0.08 + np.sin(2 * np.pi * 220 * t) * 0.04
    for k in range(14):
        add(sew, noise(0.02, 250.0) * 0.6 + sine(1400, 0.02, 0.0005, 200.0, (1.0,)) * 0.3, k / 14, 1.0)
    s["sew"] = sew[:RATE]
    return s


if __name__ == "__main__":
    for name, sig in sfx().items():
        save_ogg(name, sig, 5)
    save_ogg("music", music_main(), 3)
    save_ogg("music_tet", music_tet(), 3)
