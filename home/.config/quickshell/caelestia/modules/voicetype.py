#!/usr/bin/env python3
"""Voice typing.  Listens to the microphone, turns each sentence into text with the speech recognition set up in
Settings > Panels > AI chat, and types it into the window you are using (wtype, or ydotool). Optionally reads it back with Kokoro.
Runs until it is stopped. Prints:  L <level> | HEARD <text> | TYPED | ERR <message> | STOP
Settings arrive as environment variables (the key is never on the command line)."""
import base64, json, os, re, shutil, signal, subprocess, sys, tempfile, time, urllib.request, uuid

E = os.environ
RUN = E.get("XDG_RUNTIME_DIR") or tempfile.gettempdir()
WAV = os.path.join(RUN, "caelestia-voicetype-%d.wav" % os.getpid())
listener = None
last = ""


def say(*a):
    print(" ".join(str(x) for x in a), flush=True)


def bye(*_):
    if listener:
        try:
            listener.kill()
        except Exception:
            pass
    try:
        os.remove(WAV)
    except OSError:
        pass
    sys.exit(0)


signal.signal(signal.SIGTERM, bye)
signal.signal(signal.SIGINT, bye)


def transcribe(path):
    key, model, url, gem = E.get("KEY", ""), E.get("MODEL", ""), E.get("URL", ""), E.get("PROVIDER", "gemini") != "llama"
    lang = E.get("LANG_HINT", "").strip()
    if not key and gem:
        raise RuntimeError("No API key yet. Add one in Settings > Panels > AI chat.")
    data = open(path, "rb").read()
    if gem:
        m = model or "gemini-3.5-flash-lite"
        body = {"contents": [{"parts": [{"text": "Transcribe this audio. Reply with only the words that were spoken, nothing else. If there is no speech, reply with nothing." + (" The language is " + lang + "." if lang else "")}, {"inline_data": {"mime_type": "audio/wav", "data": base64.b64encode(data).decode()}}]}]}
        req = urllib.request.Request("https://generativelanguage.googleapis.com/v1beta/models/%s:generateContent" % m, json.dumps(body).encode(), {"Content-Type": "application/json", "x-goog-api-key": key})
    else:
        u = (url or "https://api.groq.com/openai/v1/chat/completions").replace("/chat/completions", "/audio/transcriptions")
        m = model or ("whisper-large-v3-turbo" if "groq" in u else "whisper-1")
        b = uuid.uuid4().hex
        parts = []
        fields = {"model": m, "response_format": "json"}
        if lang:
            fields["language"] = lang
        for k, v in fields.items():
            parts.append(('--%s\r\nContent-Disposition: form-data; name="%s"\r\n\r\n%s\r\n' % (b, k, v)).encode())
        parts.append(('--%s\r\nContent-Disposition: form-data; name="file"; filename="a.wav"\r\nContent-Type: audio/wav\r\n\r\n' % b).encode() + data + b"\r\n")
        parts.append(("--%s--\r\n" % b).encode())
        req = urllib.request.Request(u, b"".join(parts), {"Content-Type": "multipart/form-data; boundary=" + b, "Authorization": "Bearer " + (key or "none")})
    try:
        j = json.load(urllib.request.urlopen(req, timeout=60))
    except urllib.error.HTTPError as e:
        try:
            msg = json.load(e).get("error", {}).get("message", "")
        except Exception:
            msg = ""
        raise RuntimeError("Speech recognition said no (%s). %s" % (e.code, msg[:200]))
    if j.get("error"):
        raise RuntimeError(str(j["error"].get("message", j["error"]))[:200])
    if gem:
        return "".join(p.get("text", "") for p in (j.get("candidates") or [{}])[0].get("content", {}).get("parts", [])).strip()
    return (j.get("text") or "").strip()


PUNCT = [("question mark", "?"), ("exclamation mark", "!"), ("exclamation point", "!"), ("full stop", "."), ("period", "."), ("comma", ","), ("colon", ":"), ("semicolon", ";"), ("open bracket", "("), ("close bracket", ")"), ("dash", " -")]
KEYS = {"new line": "Return", "newline": "Return", "enter": "Return", "press enter": "Return", "tab": "Tab", "press tab": "Tab", "escape": "Escape", "backspace": "BackSpace"}


def typer():
    for c in ("wtype", "ydotool"):
        if shutil.which(c):
            return c
    return None


def type_text(t):
    c = typer()
    if c == "wtype":
        subprocess.run(["wtype", "--", t])
    elif c == "ydotool":
        subprocess.run(["ydotool", "type", "--", t])
    else:
        raise RuntimeError("Nothing to type with. Install wtype (sudo pacman -S wtype).")


def press(k):
    c = typer()
    if c == "wtype":
        subprocess.run(["wtype", "-k", k])
    elif c == "ydotool":
        code = {"Return": "28:1 28:0", "Tab": "15:1 15:0", "Escape": "1:1 1:0", "BackSpace": "14:1 14:0"}[k].split()
        subprocess.run(["ydotool", "key"] + code)
    else:
        raise RuntimeError("Nothing to type with. Install wtype (sudo pacman -S wtype).")


def play(path):
    for c in (["pw-play"], ["paplay"], ["aplay", "-q"], ["ffplay", "-nodisp", "-autoexit", "-loglevel", "quiet"]):
        if shutil.which(c[0]):
            subprocess.run(c + [path])
            return
    raise RuntimeError("No audio player for Kokoro (needs pw-play, paplay, aplay or ffplay).")


def kokoro(text):
    voice = E.get("KVOICE") or "af_heart"
    url = E.get("KURL", "").strip()
    if url:  # a Kokoro server with the OpenAI speech api, for example Kokoro-FastAPI on http://localhost:8880/v1/audio/speech
        req = urllib.request.Request(url, json.dumps({"model": "kokoro", "input": text, "voice": voice, "response_format": "wav"}).encode(), {"Content-Type": "application/json"})
        f = os.path.join(RUN, "caelestia-voicetype-say-%d.wav" % os.getpid())
        open(f, "wb").write(urllib.request.urlopen(req, timeout=60).read())
        try:
            play(f)
        finally:
            os.remove(f)
        return
    cmd = E.get("KCMD") or 'kokoro-tts "$F" --stream --voice "$VOICE"'
    f = os.path.join(RUN, "caelestia-voicetype-say-%d.txt" % os.getpid())
    open(f, "w").write(text)
    try:
        subprocess.run(["sh", "-c", cmd], env=dict(E, F=f, TEXT=text, VOICE=voice), stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=120)
    finally:
        os.remove(f)


def handle(text):
    global last
    low = re.sub(r"[^\w\s']", "", text.lower()).strip()
    wake = E.get("WAKE", "").strip().lower()
    if wake:
        if not low.startswith(wake):
            return
        text = re.sub(r"^[\s,.:;!?-]*", "", text[len(wake):].lstrip(" ,.:;!?-") if text.lower().startswith(wake) else text[len(wake):])
        low = re.sub(r"[^\w\s']", "", text.lower()).strip()
        if not low:
            return
    if E.get("CMDS", "1") == "1":
        if low in ("stop listening", "stop dictation", "stop voice typing"):
            say("STOP")
            bye()
        if low in ("delete that", "undo that", "scratch that"):
            for _ in range(len(last)):
                press("BackSpace")
            last = ""
            return
        if low in KEYS:
            press(KEYS[low])
            last = ""
            return
    if E.get("PUNCT", "1") == "1":
        for w, p in PUNCT:
            text = re.sub(r"[\s,.]*\b%s\b[.,]?" % re.escape(w), p, text, flags=re.I)
    text = text.strip()
    if not text:
        return
    out = text + (" " if E.get("SPACE", "1") == "1" else "")
    type_text(out)
    last = out
    say("TYPED")
    if E.get("KOKORO", "0") == "1":
        try:
            kokoro(text)
        except Exception as e:
            say("ERR Kokoro: %s" % e)


def main():
    global listener
    here = os.path.dirname(os.path.abspath(__file__))
    lp = E.get("LISTEN") or os.path.join(here, "dashboard", "speak-listen.py")
    if not typer():
        say("ERR Nothing to type with. Install wtype (sudo pacman -S wtype).")
    fails = 0
    while True:
        listener = subprocess.Popen(["python3", "-u", lp, WAV, E.get("SILENCE", "900"), E.get("SENS", "1")], stdout=subprocess.PIPE, text=True)
        for line in listener.stdout:
            line = line.strip()
            if line.startswith("L ") or line == "S":
                say(line)
            elif line.startswith("ERR"):
                say(line)
            elif line == "DONE":
                break
        listener.wait()
        if not os.path.exists(WAV):
            fails += 1
            if fails > 4:
                say("ERR The microphone could not be opened.")
                time.sleep(5)
            time.sleep(1)
            continue
        fails = 0
        try:
            t = transcribe(WAV)
            os.remove(WAV)
            if t:
                say("HEARD " + t)
                handle(t)
        except Exception as e:
            say("ERR %s" % e)
            time.sleep(2)


main()
