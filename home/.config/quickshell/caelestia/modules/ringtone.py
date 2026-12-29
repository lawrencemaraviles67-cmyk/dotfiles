#!/usr/bin/env python3
"""Plays the alarm ringtone in a loop until it is killed.
ringtone.py default|samsung|custom [file] [volume 0..1] [seconds]"""
import math, os, shutil, struct, subprocess, sys, time, wave

style = sys.argv[1] if len(sys.argv) > 1 else "default"
path = sys.argv[2] if len(sys.argv) > 2 else ""
vol = float(sys.argv[3]) if len(sys.argv) > 3 else 1.0
limit = float(sys.argv[4]) if len(sys.argv) > 4 else 60.0
RATE = 44100


def tone(f, dur, amp=0.5):
    n = int(RATE * dur)
    out = []
    for i in range(n):
        t = i / RATE
        env = min(1, t / 0.005) * math.exp(-t * 4.5)
        s = math.sin(2 * math.pi * f * t) + 0.35 * math.sin(2 * math.pi * f * 2 * t) * math.exp(-t * 6) + 0.12 * math.sin(2 * math.pi * f * 3.01 * t)
        out.append(s * env * amp)
    return out


def melody():
    # an original, soft, rising chime in the style of a phone's morning tune
    notes = [(523.25, .22), (659.25, .22), (783.99, .22), (1046.5, .45), (987.77, .22), (783.99, .22), (880.0, .22), (659.25, .55)]
    buf = []
    for f, d in notes:
        t = tone(f, d + 0.6)
        start = sum(int(RATE * x[1]) for x in notes[:notes.index((f, d))])
        if len(buf) < start + len(t):
            buf += [0.0] * (start + len(t) - len(buf))
        for i, v in enumerate(t):
            buf[start + i] += v
    buf += [0.0] * int(RATE * 0.8)
    peak = max(abs(x) for x in buf) or 1
    return [x / peak * 0.8 * vol for x in buf]


def player(file):
    if shutil.which("mpv"):
        return ["mpv", "--no-video", "--really-quiet", "--volume=%d" % int(100 * vol), file]
    if shutil.which("ffplay"):
        return ["ffplay", "-nodisp", "-autoexit", "-loglevel", "quiet", "-volume", str(int(100 * vol)), file]
    if shutil.which("pw-play"):
        return ["pw-play", "--volume", str(vol), file]
    return ["paplay", file]


if style == "samsung":
    wav = os.path.join(os.environ.get("XDG_RUNTIME_DIR", "/tmp"), "caelestia-ring-samsung.wav")
    with wave.open(wav, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, x)) * 32767)) for x in melody()))
    file = wav
elif style == "custom" and path and os.path.exists(os.path.expanduser(path)):
    file = os.path.expanduser(path)
else:
    file = ""
    for f in ("/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga", "/usr/share/sounds/freedesktop/stereo/complete.oga"):
        if os.path.exists(f):
            file = f
            break
if not file:
    sys.exit(1)
import signal
child = None


def stop(*a):
    if child:
        child.kill()
    sys.exit(0)


signal.signal(signal.SIGTERM, stop)
signal.signal(signal.SIGINT, stop)
end = time.time() + limit
while time.time() < end:
    child = subprocess.Popen(player(file), stderr=subprocess.DEVNULL)
    child.wait()
    time.sleep(0.4 if style != "default" else 0.7)
