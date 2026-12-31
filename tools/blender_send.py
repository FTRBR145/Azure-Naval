"""Send a Python file (or stdin) to the open Blender window: python bl.py [file.py]"""
import json, os, socket, sys
if len(sys.argv) > 1:  # scripts find their neighbours through __file__, as under blender -P
    code = f"__file__ = r'{os.path.abspath(sys.argv[1])}'\n" + open(sys.argv[1], encoding="utf-8").read()
else:
    code = sys.stdin.read()
s = socket.create_connection(("127.0.0.1", 9876), timeout=120)
s.sendall(json.dumps({"type": "execute", "code": code, "strict_json": False}).encode() + b"\0")
buf = b""
while not buf.endswith(b"\0"):
    part = s.recv(65536)
    if not part: break
    buf += part
print(json.dumps(json.loads(buf.rstrip(b"\0")), indent=1))
