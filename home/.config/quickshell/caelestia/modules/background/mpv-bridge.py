# Reads "property value" lines on stdin and keeps mpv's IPC socket in sync with them.
import json, os, select, socket, sys

path = sys.argv[1]
want, sent, sock, buf = {}, {}, None, b""

while True:
    fds = [0] + ([sock] if sock else [])
    ready, _, _ = select.select(fds, [], [], 0.3)
    if 0 in ready:
        chunk = os.read(0, 4096)
        if not chunk:
            break
        buf += chunk
        *lines, buf = buf.split(b"\n")
        for line in lines:
            try:
                k, v = line.decode().split()
                want[k] = float(v)
            except ValueError:
                pass
    try:
        if sock is None:
            sock = socket.socket(socket.AF_UNIX)
            sock.settimeout(1)
            sock.connect(path)
            sent = {}
        elif sock in ready and not sock.recv(65536):
            raise OSError("mpv went away")
        for k, v in want.items():
            if sent.get(k) != v:
                sock.sendall((json.dumps({"command": ["set_property", k, v]}) + "\n").encode())
                sent[k] = v
    except OSError:
        if sock:
            sock.close()
        sock = None
