#!/usr/bin/env python3
"""What's this?  whatsthis.py region|full

Takes a screenshot (a region you draw, or the whole screen), sends it to the AI you set up in Settings > Panels > AI chat
(Gemini, or an OpenAI compatible one such as Groq or Ollama) and prints a JSON line:  {"text": "..."}  or  {"error": "..."}.
The key is read from the KEY environment variable, never from the command line.
Environment: KEY, MODEL, URL, PROVIDER (gemini|llama), ASK (the question)."""
import base64, json, os, subprocess, sys, tempfile, time, urllib.request


def out(**k):
    print(json.dumps(k), flush=True)
    sys.exit(0)


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else "region"
    run = os.environ.get("XDG_RUNTIME_DIR", "/tmp")
    f = os.path.join(run, "caelestia-whatsthis-%d.jpg" % os.getpid())
    time.sleep(0.5)  # the panel that was clicked closes first
    try:
        if mode == "region":
            try:
                g = subprocess.run(["slurp"], capture_output=True, text=True)
            except FileNotFoundError:
                out(error="slurp is not installed (sudo pacman -S slurp)")
            if g.returncode != 0 or not g.stdout.strip():
                out(cancelled=True)
            cmd = ["grim", "-t", "jpeg", "-q", "85", "-g", g.stdout.strip(), f]
        else:
            cmd = ["grim", "-t", "jpeg", "-q", "80", "-s", "0.6", f]
        try:
            r = subprocess.run(cmd, capture_output=True, text=True)
        except FileNotFoundError:
            out(error="grim is not installed (sudo pacman -S grim)")
        if r.returncode != 0:
            out(error="Could not take the screenshot: " + (r.stderr.strip() or "grim failed") + " (needs grim" + (" and slurp" if mode == "region" else "") + ")")
        b64 = base64.b64encode(open(f, "rb").read()).decode()
    finally:
        try:
            os.remove(f)
        except OSError:
            pass
    key = os.environ.get("KEY", "")
    model = os.environ.get("MODEL", "")
    url = os.environ.get("URL", "")
    ask = os.environ.get("ASK") or "What is this? Explain what the screenshot shows, briefly and clearly. If it is an error or a settings screen, say what it means and what to do."
    gem = os.environ.get("PROVIDER", "gemini") != "llama"
    if gem:
        body = {"contents": [{"role": "user", "parts": [{"text": ask}, {"inline_data": {"mime_type": "image/jpeg", "data": b64}}]}]}
        head = {"Content-Type": "application/json", "x-goog-api-key": key}
    else:
        body = {"model": model, "messages": [{"role": "user", "content": [{"type": "text", "text": ask}, {"type": "image_url", "image_url": {"url": "data:image/jpeg;base64," + b64}}]}]}
        head = {"Content-Type": "application/json", "Authorization": "Bearer " + (key or "none")}
    if not key and gem:
        out(error="No API key yet. Add one in Settings > Panels > AI chat.")
    try:
        req = urllib.request.Request(url, json.dumps(body).encode(), head)
        j = json.load(urllib.request.urlopen(req, timeout=90))
    except urllib.error.HTTPError as e:
        try:
            m = json.load(e).get("error", {}).get("message", "")
        except Exception:
            m = ""
        out(error="The AI said no (%s). %s" % (e.code, m[:300]))
    except Exception as e:
        out(error="No answer came back: %s" % e)
    if j.get("error"):
        out(error=str(j["error"].get("message", j["error"]))[:300])
    t = "".join(p.get("text", "") for p in (j.get("candidates") or [{}])[0].get("content", {}).get("parts", [])) if gem else (j.get("choices") or [{}])[0].get("message", {}).get("content", "")
    out(text=t.strip() or "No answer came back. The model may not read pictures.")


main()
