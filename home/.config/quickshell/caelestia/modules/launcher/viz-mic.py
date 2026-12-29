#!/usr/bin/env python3
"""usage: viz-mic.py [noise-suppression strength, 0 = off] [gate 0..1]
Listens to the microphone and prints 16 loudness bands about 15 times a second: B v0 v1 ... v15 (each 0..1)."""
import array, math, shutil, signal, subprocess, sys

RATE = 16000
NS = float(sys.argv[1]) if len(sys.argv) > 1 else 0.0
GATE = float(sys.argv[2]) if len(sys.argv) > 2 else 0.0
N = 1024
if shutil.which("pw-record"):
    cmd = ["pw-record", "--rate", str(RATE), "--channels", "1", "--format", "s16", "-"]
elif shutil.which("ffmpeg"):
    cmd = ["ffmpeg", "-loglevel", "error", "-f", "pulse", "-i", "default", "-ar", str(RATE), "-ac", "1", "-f", "s16le", "-"]
else:
    sys.exit(2)
p = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
signal.signal(signal.SIGTERM, lambda *a: (p.kill(), sys.exit(0)))
freqs = [60 * (6000 / 60) ** (i / 15) for i in range(16)]
coef = [2 * math.cos(2 * math.pi * f / RATE) for f in freqs]
win = [0.5 - 0.5 * math.cos(2 * math.pi * k / (N - 1)) for k in range(N)]
floor = [None] * 16  # slowly learned level of the steady noise in each band
n_fr = 0
while True:
    data = p.stdout.read(N * 2)
    if not data or len(data) < N * 2:
        break
    a = array.array("h")
    a.frombytes(data)
    x = [a[k] * win[k] for k in range(N)]
    out = []
    raw = []
    for c in coef:
        s1 = s2 = 0.0
        for v in x:
            s0 = v + c * s1 - s2
            s2 = s1
            s1 = s0
        mag = math.sqrt(max(0.0, s1 * s1 + s2 * s2 - c * s1 * s2)) / (N / 4)
        raw.append(mag)
    n_fr += 1
    for i, mag in enumerate(raw):
        if NS > 0:
            f = floor[i]
            # the floor falls quickly to a quieter moment and creeps up slowly, so speech never becomes "noise"
            f = mag if f is None else (f + (mag - f) * (0.25 if mag < f else 0.006))
            floor[i] = f
            mag = max(0.0, mag - f * 1.25 * NS)
        lv = min(1.0, (mag / 2200) ** 0.55)
        if lv < GATE:
            lv = 0.0
        out.append("%.3f" % lv)
    print("B " + " ".join(out), flush=True)
