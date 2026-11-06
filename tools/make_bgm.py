#!/usr/bin/env python3
"""엠버폴 메뉴 BGM 합성 (디아2 느낌: 느린 나일론 기타 아르페지오 + 낮은 현악 드론 + 바람 + 긴 잔향).
원본 음원 없이 Karplus-Strong 현 모델로 직접 만든다.  사용: python3 tools/make_bgm.py
출력: godot/audio/menu.ogg (약 54초, 끊김 없이 반복)
"""
import os, subprocess, wave
import numpy as np

SR = 32000
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "godot", "audio", "menu.ogg")
rng = np.random.default_rng(7)

NOTE = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5, "F#": 6, "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}
def hz(n):  # "E2" 같은 음이름 → 주파수
    name, octv = n[:-1], int(n[-1])
    return 440.0 * 2 ** ((NOTE[name] + 12 * (octv + 1) - 69) / 12)

def pluck(f, dur, amp=0.5, bright=0.5, decay=0.996):
    n = int(SR * dur)
    N = max(2, int(SR / f))
    y = np.zeros(n + N + 1)
    burst = rng.uniform(-1, 1, N)
    # 손가락 퉁김: 저역 통과된 잡음
    for _ in range(int(3 * (1 - bright)) + 1):
        burst = 0.5 * (burst + np.roll(burst, 1))
    y[:N] = burst
    i = N
    while i < n + N:
        j = min(i + N, n + N)
        L = j - i
        y[i:j] = decay * 0.5 * (y[i - N:i - N + L] + y[i - N - 1:i - N - 1 + L] if i - N - 1 >= 0 else y[i - N:i - N + L])
        i = j
    out = y[N:N + n]
    env = np.minimum(1, np.arange(n) / (SR * 0.004))
    return amp * out * env

def drone(f, dur, amp):
    t = np.arange(int(SR * dur)) / SR
    v = np.zeros_like(t)
    for k, a in [(1, 1), (2, .45), (3, .22), (4, .1)]:
        v += a * np.sin(2 * np.pi * f * k * t + rng.uniform(0, 6) + 0.6 * np.sin(2 * np.pi * 0.11 * t))
    lfo = 0.75 + 0.25 * np.sin(2 * np.pi * 0.07 * t)
    fade = np.minimum(1, np.minimum(t / 3, (dur - t) / 3))
    return amp * v * lfo * fade

def wind(dur, amp):
    n = int(SR * dur)
    x = rng.normal(0, 1, n)
    # 느리게 움직이는 저역 통과 → 바람 소리
    k = 220
    x = np.convolve(x, np.ones(k) / k, mode="same")
    t = np.arange(n) / SR
    g = 0.5 + 0.5 * np.sin(2 * np.pi * 0.05 * t) * np.sin(2 * np.pi * 0.013 * t + 1)
    return amp * x * g / (np.abs(x).max() + 1e-9)

def reverb(x, secs=3.2, mix=0.38):
    n = int(SR * secs)
    ir = rng.normal(0, 1, n) * np.exp(-np.arange(n) / (SR * secs / 6.5))
    ir = np.convolve(ir, np.ones(6) / 6, mode="same")
    ir /= np.sqrt((ir ** 2).sum())
    L = len(x) + n
    nf = 1 << (L - 1).bit_length()
    wet = np.fft.irfft(np.fft.rfft(x, nf) * np.fft.rfft(ir, nf), nf)[:len(x) + n]
    # 꼬리를 앞쪽으로 접어 넣어 끊김 없는 반복
    tail = wet[len(x):]
    wet = wet[:len(x)].copy()
    wet[:len(tail)] += tail
    return (1 - mix) * x + mix * wet * 0.9

BEAT = 60 / 66
BAR = BEAT * 4
# 진행 (E 단조, 디아2 마을 분위기): 각 마디 = (베이스, 아르페지오 음들)
PROG = [
    ("E2", ["E3", "B3", "E4", "G4", "B4", "G4", "E4", "B3"]),
    ("E2", ["E3", "B3", "E4", "F#4", "B4", "F#4", "E4", "B3"]),
    ("C2", ["C3", "G3", "E4", "G4", "B4", "G4", "E4", "G3"]),
    ("B1", ["B2", "F#3", "D#4", "A4", "B4", "A4", "D#4", "F#3"]),
    ("A1", ["A2", "E3", "C4", "E4", "A4", "E4", "C4", "E3"]),
    ("E2", ["E3", "B3", "E4", "G4", "B4", "G4", "E4", "B3"]),
    ("F#2", ["F#3", "C4", "E4", "A4", "C5", "A4", "E4", "C4"]),
    ("B1", ["B2", "F#3", "D#4", "F#4", "A4", "F#4", "D#4", "B3"]),
]
# 두 번째 바퀴 멜로디 (고음 단음, 느리게)
MEL = {8: [("B4", 0, 2), ("G4", 2, 2)], 9: [("A4", 0, 3), ("F#4", 3, 1)], 10: [("G4", 0, 2), ("E4", 2, 2)],
       11: [("D#4", 0, 4)], 12: [("C5", 0, 2), ("B4", 2, 2)], 13: [("G4", 0, 2), ("E4", 2, 2)],
       14: [("E4", 0, 2), ("C4", 2, 2)], 15: [("D#4", 0, 2), ("B3", 2, 2)]}

def main():
    bars = PROG + PROG
    total = BAR * len(bars)
    n = int(SR * total)
    mix = np.zeros(n + SR * 4)
    def add(sig, t0):
        i = int(t0 * SR)
        e = min(len(mix), i + len(sig))
        mix[i:e] += sig[:e - i]
    for b, (bass, arp) in enumerate(bars):
        t0 = b * BAR
        add(pluck(hz(bass), 4.5, 0.5, 0.2, 0.9985), t0)
        for k, nt in enumerate(arp):
            jitter = rng.uniform(-0.012, 0.012)
            add(pluck(hz(nt), 3.0, 0.26 if k else 0.3, 0.45, 0.9975), t0 + k * BEAT / 2 + jitter)
        for nt, beat, ln in MEL.get(b, []):
            add(pluck(hz(nt), ln * BEAT + 1.5, 0.34, 0.75, 0.9982), t0 + beat * BEAT + 0.02)
            add(pluck(hz(nt) * 1.003, ln * BEAT + 1.5, 0.12, 0.75, 0.9982), t0 + beat * BEAT + 0.05)
    mix = mix[:n] + mix[n:n + SR * 4].sum() * 0  # 길이 고정
    t = np.arange(n) / SR
    mix += drone(hz("E1"), total, 0.06) + drone(hz("B1"), total, 0.03)
    mix += wind(total, 0.05)
    mix = reverb(mix)
    mix = np.tanh(mix * 1.4) / np.tanh(1.4)
    mix *= 0.85 / np.abs(mix).max()
    # 반복 이음새를 부드럽게 (앞뒤 0.3초 교차)
    x = int(SR * .3)
    mix[:x] = mix[:x] * np.linspace(0, 1, x) + mix[-x:] * np.linspace(1, 0, x)
    mix = mix[:-x]
    pcm = (mix * 32000).astype(np.int16)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    wav = OUT.replace(".ogg", ".wav")
    with wave.open(wav, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(pcm.tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis", "-q:a", "4", OUT], check=True)
    os.remove(wav)
    print("완료", OUT, "%.1f초" % (len(pcm) / SR))

if __name__ == "__main__":
    main()
