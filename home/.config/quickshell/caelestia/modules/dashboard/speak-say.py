#!/usr/bin/env python3
"""Speaks text out loud with espeak-ng or the Fish Audio API and prints the loudness over time so the shape can follow it.
environment: TEXT ENGINE(espeak|fish) ESV(voice) ESS(speed) ESP(pitch) FKEY FVOICE FMODEL
prints:  ENV [json list, one number per 50 ms], PLAY, END   or   ERR <why>"""
import array, json, math, os, re, shutil, signal, subprocess, sys, tempfile, urllib.request, wave

kids = []


def bye(*a):
    for k in kids:
        try:
            k.kill()
        except Exception:
            pass
    sys.exit(0)


signal.signal(signal.SIGTERM, bye)


def say(*a):
    print(*a, flush=True)


def clean(t):
    t = re.sub(r"```.*?```", " ", t, flags=re.S)
    t = re.sub(r"!?\[([^\]]*)\]\([^)]*\)", r"\1", t)
    t = re.sub(r"https?://\S+", " link ", t)
    t = re.sub(r"[*_`#>~|]+", "", t)
    t = re.sub(r"^\s*[-+]\s+", "", t, flags=re.M)
    t = re.sub(r"\s+", " ", t).strip()
    return t[:1800]


text = clean(os.environ.get("TEXT", ""))
if not text:
    say("END")
    sys.exit(0)
engine = os.environ.get("ENGINE", "espeak")
tmp = tempfile.mkdtemp(prefix="caelestia-speak-")
raw = os.path.join(tmp, "raw")
wav = os.path.join(tmp, "out.wav")
try:
    if engine == "fish":
        key = os.environ.get("FKEY", "")
        if not key:
            say("ERR Add your Fish Audio API key in the speak mode settings.")
            sys.exit(1)
        body = {"text": text, "format": "wav", "normalize": True, "latency": "normal"}
        if os.environ.get("FVOICE"):
            body["reference_id"] = os.environ["FVOICE"]
        req = urllib.request.Request("https://api.fish.audio/v1/tts", data=json.dumps(body).encode(), method="POST", headers={"Authorization": "Bearer " + key, "Content-Type": "application/json", "model": os.environ.get("FMODEL") or "s1"})
        try:
            with urllib.request.urlopen(req, timeout=90) as r:
                open(raw, "wb").write(r.read())
        except Exception as e:
            msg = str(e)
            if hasattr(e, "read"):
                try:
                    msg += " " + e.read().decode()[:160]
                except Exception:
                    pass
            say("ERR Fish Audio: " + msg)
            sys.exit(1)
    else:
        if not shutil.which("espeak-ng"):
            say("ERR espeak-ng is not installed (sudo pacman -S espeak-ng).")
            sys.exit(1)
        subprocess.run(["espeak-ng", "-v", os.environ.get("ESV") or "en", "-s", os.environ.get("ESS") or "170", "-p", os.environ.get("ESP") or "50", "-w", raw, text], check=False)
    if not os.path.exists(raw) or os.path.getsize(raw) < 100:
        say("ERR No sound came back from the voice engine.")
        sys.exit(1)
    if shutil.which("ffmpeg"):
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", raw, "-ar", "22050", "-ac", "1", wav], stdin=subprocess.DEVNULL)
    else:
        wav = raw
    env = []
    try:
        with wave.open(wav, "rb") as w:
            ch, sw, fr = w.getnchannels(), w.getsampwidth(), w.getframerate()
            step = int(fr * 0.05)
            while True:
                b = w.readframes(step)
                if not b:
                    break
                if sw == 2:
                    a = array.array("h")
                    a.frombytes(b[: len(b) // 2 * 2])
                    env.append(math.sqrt(sum(v * v for v in a) / max(1, len(a))))
        if env:
            top = sorted(env)[int(len(env) * 0.95) - 1 if len(env) > 20 else -1] or 1
            env = [round(min(1.0, v / top), 3) for v in env]
    except Exception:
        env = []
    say("ENV " + json.dumps(env))
    for p in (["pw-play", wav], ["paplay", wav], ["ffplay", "-nodisp", "-autoexit", "-loglevel", "quiet", wav], ["aplay", "-q", wav]):
        if shutil.which(p[0]):
            say("PLAY")
            k = subprocess.Popen(p, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, stdin=subprocess.DEVNULL)
            kids.append(k)
            k.wait()
            break
    else:
        say("ERR No audio player found (pw-play, paplay, ffplay or aplay).")
        sys.exit(1)
    say("END")
finally:
    shutil.rmtree(tmp, ignore_errors=True)
