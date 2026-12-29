#!/usr/bin/env python3
"""Listens to the microphone until one sentence has been said, writes it as a 16 kHz mono wav and exits.
usage: speak-listen.py <out.wav> <silence ms> <sensitivity>
prints:  L <0..1> mic level, S speech started, DONE the wav is ready"""
import array, math, shutil, signal, subprocess, sys, time, wave

out = sys.argv[1]
silence_ms = int(sys.argv[2]) if len(sys.argv) > 2 else 1200
sens = float(sys.argv[3]) if len(sys.argv) > 3 else 1.0
RATE = 16000
FRAME = 480  # 30 ms
if shutil.which("pw-record"):
    cmd = ["pw-record", "--rate", str(RATE), "--channels", "1", "--format", "s16", "-"]
elif shutil.which("ffmpeg"):
    cmd = ["ffmpeg", "-loglevel", "error", "-f", "pulse", "-i", "default", "-ar", str(RATE), "-ac", "1", "-f", "s16le", "-"]
else:
    print("ERR no pw-record or ffmpeg", flush=True)
    sys.exit(2)
p = subprocess.Popen(cmd, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
signal.signal(signal.SIGTERM, lambda *a: (p.kill(), sys.exit(0)))


def rms(buf):
    s = 0
    for v in buf:
        s += v * v
    return math.sqrt(s / max(1, len(buf)))


def emit(n):
    print(n, flush=True)


pre, voiced, started = [], [], False
floor, calib, hot, quiet, last_l = 0.0, 0, 0, 0, 0.0
need_quiet = max(3, int(silence_ms / 30))
t0 = time.time()
raw = p.stdout
while True:
    data = raw.read(FRAME * 2)
    if not data or len(data) < FRAME * 2:
        break
    fr = array.array("h")
    fr.frombytes(data)
    r = rms(fr)
    if calib < 15:
        floor += r / 15
        calib += 1
        continue
    thr = max(floor * 3.2, 380) / max(0.2, sens)
    now = time.time()
    if now - last_l > 0.06:
        emit("L %.3f" % min(1.0, r / 7000))
        last_l = now
    if not started:
        pre.append(data)
        pre = pre[-12:]
        hot = hot + 1 if r > thr else 0
        if hot >= 4:
            started = True
            voiced = list(pre)
            quiet = 0
            t0 = now
            emit("S")
    else:
        voiced.append(data)
        quiet = quiet + 1 if r < thr * 0.7 else 0
        if quiet >= need_quiet or now - t0 > 40:
            if len(voiced) * 0.03 - quiet * 0.03 < 0.35:
                started, voiced, hot = False, [], 0
                continue
            break
p.kill()
with wave.open(out, "wb") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(RATE)
    w.writeframes(b"".join(voiced))
emit("DONE")
