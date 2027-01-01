#!/usr/bin/env python3
"""배경음악 다듬기: 원본 mp3 → 끊긴 티 없이 도는 ogg.  python3 tools/bgm_loop.py <원본폴더> [이름…]
1) 끝의 잦아드는 부분을 잘라 냄  2) 앞쪽 S초와 뒤쪽 E초 중 화음·음색·박자가 가장 닮은 두 곳을 찾음
3) E 직전에 S 직전 소리를 겹쳐 섞어 E→S 로 되돌아가도 이어지게 함  4) 크기를 맞추고(LUFS) 폰에서 안 들리는 맨 아래 소리를 걷음
결과: godot/audio/bgm/<이름>.ogg, loops.json(S초)"""
import sys, os, json, subprocess, re
import numpy as np
from scipy.signal import butter, sosfiltfilt
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); OUT = R + '/godot/audio/bgm'; SR = 44100
LU = {'town': -20, 'field': -20, 'cave': -21, 'crypt': -20, 'abbey': -20, 'tomb': -20, 'library': -20.5, 'temple': -20, 'ember': -20, 'named': -17.5, 'boss': -17}
def load(f):
    b = subprocess.run(['ffmpeg', '-v', 'error', '-i', f, '-ac', '2', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True).stdout
    return np.frombuffer(b, 'f4').reshape(-1, 2).astype('f8')
def lufs(x):
    p = subprocess.run(['ffmpeg', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '-', '-af', 'ebur128', '-f', 'null', '-'], input=x.astype('f4').tobytes(), capture_output=True).stderr.decode()
    return float(re.findall(r'I:\s+(-?[\d.]+) LUFS', p)[-1])
H = 1024; N = 4096
def feats(x):
    m = x.mean(1); n = (len(m) - N) // H; w = np.hanning(N); fr = np.fft.rfftfreq(N, 1 / SR)
    M = np.abs(np.fft.rfft(np.stack([m[i * H:i * H + N] * w for i in range(n)]), axis=1))
    ch = np.zeros((n, 12)); ok = (fr > 80) & (fr < 4000); pc = np.round(12 * np.log2(fr[ok] / 440)).astype(int) % 12
    for k in range(12): ch[:, k] = M[:, ok][:, pc == k].sum(1)
    ed = np.geomspace(60, 14000, 21); bd = np.stack([np.log(1e-3 + M[:, (fr >= a) & (fr < b)].sum(1)) for a, b in zip(ed, ed[1:])], 1)
    ch /= np.linalg.norm(ch, axis=1, keepdims=True) + 1e-6; on = np.maximum(0, np.diff(bd, axis=0, prepend=bd[:1])); bd = bd - bd.mean(0); bd /= bd.std() + 1e-6
    return ch, bd, on / (on.std() + 1e-6), M
def onset(m, h=88):                                              # 2ms 간격으로 소리가 시작되는 세기
    i = np.arange(0, len(m) - 512, h); M = np.log(1 + 30 * np.abs(np.fft.rfft(np.stack([m[a:a + 512] for a in i]) * np.hanning(512), axis=1)))
    o = np.maximum(0, np.diff(M, axis=0)).sum(1); return np.convolve(o - o.mean(), np.ones(3) / 3, 'same')
def go(name, src):
    x = load(src); x = sosfiltfilt(butter(2, 45, 'high', fs=SR, output='sos'), x, axis=0); x0 = x
    low = sosfiltfilt(butter(1, 260, 'low', fs=SR, output='sos'), x, axis=0); hp = butter(4, 300, 'high', fs=SR, output='sos')
    for cut in (0, 3, 6, 9, 12, 16, 20):                                # 폰 스피커에서 들리게: 낮은 소리가 너무 많으면 그만큼 눌러 줌
        x = x0 - low * (1 - 10 ** (-cut / 20)); tg = LU[re.match('[a-z]+', name)[0]]
        if 20 * np.log10(np.sqrt((sosfiltfilt(hp, x, axis=0) ** 2).mean()) + 1e-9) + tg - lufs(x) > -28.5: break
    cut_db = cut
    fight = name.startswith(('boss', 'named')); ch, bd, on, M = feats(x); n = len(ch); t = H / SR
    e = np.convolve((M ** 2).sum(1), np.ones(int(1 / t)) / int(1 / t), 'same'); db = 10 * np.log10(e + 1e-9); mid = np.median(db)
    end = n - 1
    while end > n * .6 and db[end] < mid - 5: end -= 1        # 끝에서 잦아드는 부분
    end -= int(.8 / t)
    first = 0
    while db[first] < mid - 14: first += 1
    F = np.concatenate([ch * 2.2, bd * .55, on * (.5 if fight else .3)], 1); W = int(1.6 / t); X = .35 if fight else .9
    lo = first + int((X + .1) / t); lo = max(lo, W); hiS = int(n * .45); mn = int((34 if fight else 46) / t); best = None
    P = np.lib.stride_tricks.sliding_window_view(F, 2 * W, axis=0)     # [i] = i-W … i+W 를 가운데로
    for S in range(lo, hiS):
        a = P[S - W]; Es = np.arange(S + mn, end)
        if not len(Es) or Es[-1] - W >= len(P): Es = Es[Es - W < len(P)]
        if not len(Es): break
        d = ((P[Es - W] - a) ** 2).mean((1, 2)) ; sc = d - .10 * (Es - S) * t / 60
        i = int(sc.argmin())
        if best is None or sc[i] < best[0]: best = (sc[i], S, int(Es[i]), d[i])
    typ = np.median(((F[lo:hiS] - F[lo + mn // 2:hiS + mn // 2]) ** 2).mean(1))
    _, S, E, d = best; s = S * H + N // 2; en = E * H + N // 2
    m = x.mean(1); h = 88; q = int(min(4.0, s / SR - .1) * SR); q2 = min(int(6.0 * SR), len(m) - en - int(.1 * SR)); r = 35      # 앞 4초·뒤 6초의 박을 서로 대 봄 (±70ms)
    a = onset(m[s - q:s + q2], h); b = onset(m[en - q - r * h:en + q2 + r * h], h); co2 = [float((a * b[i:i + len(a)]).sum() / np.sqrt((a ** 2).sum() * (b[i:i + len(a)] ** 2).sum())) for i in range(2 * r)]
    beat = max(co2); en += (int(np.argmax(co2)) - r) * h
    r = int((.004 if beat > .3 else .05) * SR); q = min(int(1.0 * SR), s); a = m[s - q:s + q]; b = m[en - q - r:en + q + r]     # 그 언저리에서 물결까지 맞춤
    c = np.array([(a * b[i:i + len(a)]).sum() for i in range(0, 2 * r, 2)]).repeat(2)
    en += int(c.argmax()) - r                                   # 물결까지 맞춤
    k = int(X * SR); u = np.linspace(0, 1, k)[:, None]; y = x[:en].copy(); 
    if s - k < 0: k = s; u = np.linspace(0, 1, k)[:, None]
    A1 = x[en - k:en]; B1 = x[s - k:s]; co = float((A1 * B1).sum() / np.sqrt((A1 ** 2).sum() * (B1 ** 2).sum() + 1e-9)); co = max(0, co)
    f1 = np.cos(u * np.pi / 2); f2 = np.sin(u * np.pi / 2); nm = np.sqrt(f1 ** 2 + f2 ** 2 + 2 * co * f1 * f2)
    y[en - k:en] = (A1 * f1 + B1 * f2) / nm
    cut = max(0, first * H - int(.05 * SR)); y = y[cut:]; s -= cut; y[:int(.02 * SR)] *= np.linspace(0, 1, int(.02 * SR))[:, None]
    tgt = LU[re.match('[a-z]+', name)[0]]; gain = 10 ** ((tgt - lufs(y)) / 20); y *= gain; pk = np.abs(y).max()
    if pk > .84: y = np.where(np.abs(y) > .6, np.sign(y) * (.6 + .24 * np.tanh((np.abs(y) - .6) / .24)), y)
    os.makedirs(OUT, exist_ok=True); o = f'{OUT}/{name}.ogg'
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '-', '-c:a', 'libvorbis', '-q:a', '3', '-map_metadata', '-1', o], input=y.astype('f4').tobytes(), check=True)
    P2 = (np.abs(np.fft.rfft(y.mean(1))) ** 2); fr = np.fft.rfftfreq(len(y), 1 / SR); hi = P2[fr > 300].sum() / P2.sum()
    j = f'{OUT}/loops.json'; import fcntl; lk = open('/tmp/bgm.lock', 'w'); fcntl.flock(lk, fcntl.LOCK_EX); L = json.load(open(j)) if os.path.exists(j) else {}; L[name] = round(s / SR, 5); open(j, 'w').write(json.dumps(L, indent=0, sort_keys=True)); lk.close()
    print(f'{name:9s} 낮은소리 -{cut_db}dB 원본 {len(x)/SR:.0f}s → {len(y)/SR:.1f}s, 되돌아감 {s/SR:.1f}s (도는 길이 {(len(y)-s)/SR:.1f}s) 다름 {d:.2f}/보통 {typ:.2f} 박 닮음 {beat:.2f} 맞물림 {co:.2f} | 폰 소리(300Hz↑) {20*np.log10(np.sqrt((y**2).mean()*hi)):.0f}dB {hi*100:.0f}% | 끝 크기 {db[end]-mid:.0f} | {os.path.getsize(o)//1024}KB')
d = sys.argv[1]; names = sys.argv[2:] or sorted(f[:-4] for f in os.listdir(d) if f.endswith('.mp3'))
for nm in names: go(nm, f'{d}/{nm}.mp3')
