"""Puts a test copy of the game into the local place: src plus the hooks and scripts of this folder.

Usage: python tools/playtest/sync_test.py [--dry]   (close the place in Studio first)
The project itself is never touched. Run tools/sync_place.py afterwards to put the clean game back.
"""
import pathlib, shutil, subprocess, sys, tempfile

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[1]
COPY = pathlib.Path(tempfile.gettempdir()) / "azure_naval_testcopy"


def insert(path, anchor, code, before):
    text = path.read_text(encoding="utf-8")
    assert text.count(anchor) == 1, f"{path.name}: anchor not found exactly once"
    path.write_text(text.replace(anchor, code + anchor if before else anchor + code), encoding="utf-8", newline="\n")


if COPY.exists():
    shutil.rmtree(COPY)
shutil.copytree(ROOT / "src", COPY / "src")
(COPY / "tools").mkdir()
shutil.copy(ROOT / "tools" / "sync_place.py", COPY / "tools")
shutil.copytree(HERE / "scripts", COPY / "src" / "tests")
insert(COPY / "src/client/init.client.lua", "\tlocal move = Controls.Move()\n", (HERE / "client_hook.lua").read_text(encoding="utf-8"), False)
insert(COPY / "src/server/init.server.lua", "Match.Run()\n", (HERE / "server_hook.lua").read_text(encoding="utf-8"), True)
if "--dry" in sys.argv:
    print("test copy in", COPY)
else:
    subprocess.run([sys.executable, str(COPY / "tools/sync_place.py")], check=True)
