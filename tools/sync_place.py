"""Write every script in src/ into the .rbxl place file, matched by script name.

Usage: python tools/sync_place.py [place.rbxl]      (close the place in Studio first)
The scripts must already exist in the place. Prints name, length and hash of each source;
tools/hash.luau-style check: h = 5381, h = (h * 33 + byte) % 2^32.
"""
import pathlib, struct, sys
import zstandard

ROOT = pathlib.Path(__file__).resolve().parent.parent
PLACE = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else r"D:\games\Place1.rbxl")
CLIENT_SERVER = {"server": "AzureNavalServer", "client": "AzureNavalClient"}


def sources():
    found = {}
    for path in sorted((ROOT / "src").rglob("*.lua")):
        name = CLIENT_SERVER[path.parent.name] if path.name.startswith("init.") else path.stem
        assert name not in found, f"duplicate script name {name}"
        text = path.read_text(encoding="utf-8").replace("\r\n", "\n").rstrip() + "\n"
        found[name] = text.encode("utf-8")
    return found


def digest(data):
    h = 5381
    for b in data:
        h = (h * 33 + b) % 2**32
    return h


def lz4_block(src, size):
    out, i = bytearray(), 0
    while i < len(src):
        token = src[i]; i += 1
        n = token >> 4
        if n == 15:
            while True:
                b = src[i]; i += 1; n += b
                if b != 255: break
        out += src[i:i + n]; i += n
        if i >= len(src): break
        offset = src[i] | src[i + 1] << 8; i += 2
        n = (token & 15) + 4
        if token & 15 == 15:
            while True:
                b = src[i]; i += 1; n += b
                if b != 255: break
        start = len(out) - offset
        for k in range(n):
            out.append(out[start + k])
    assert len(out) == size, (len(out), size)
    return bytes(out)


def chunks(blob):
    pos = 32
    while pos < len(blob):
        name = blob[pos:pos + 4]
        packed, size = struct.unpack_from("<II", blob, pos + 4)
        length = packed or size
        body = blob[pos + 16:pos + 16 + length]
        raw = blob[pos:pos + 16 + length]
        if packed:
            if body[:4] == b"\x28\xb5\x2f\xfd":
                data = zstandard.ZstdDecompressor().decompress(body, max_output_size=size)
            else:
                data = lz4_block(body, size)
        else:
            data = body
        yield name, data, raw
        pos += 16 + length


def strings(data, pos, count):
    values = []
    for _ in range(count):
        n = struct.unpack_from("<I", data, pos)[0]
        values.append(data[pos + 4:pos + 4 + n]); pos += 4 + n
    assert pos == len(data)
    return values


def main():
    wanted, blob = sources(), PLACE.read_bytes()
    assert blob[:14] == b"<roblox!\x89\xff\x0d\x0a\x1a\x0a"
    parsed = list(chunks(blob))
    counts, class_names, names = {}, {}, {}
    for kind, data, _ in parsed:
        if kind == b"INST":
            cid, n = struct.unpack_from("<II", data)
            class_names[cid] = data[8:8 + n].decode()
            counts[cid] = struct.unpack_from("<I", data, 9 + n)[0]
    script_classes = {c for c, n in class_names.items() if n in ("Script", "LocalScript", "ModuleScript")}

    def prop(data):
        cid, n = struct.unpack_from("<II", data)
        return cid, data[8:8 + n].decode(), data[8 + n], 9 + n

    for kind, data, _ in parsed:
        if kind == b"PROP":
            cid, name, _, pos = prop(data)
            if name == "Name" and cid in script_classes:
                names[cid] = [v.decode() for v in strings(data, pos, counts[cid])]
    out, done = bytearray(blob[:32]), set()
    for kind, data, raw in parsed:
        if kind == b"PROP":
            cid, name, kindbyte, pos = prop(data)
            if name == "Source" and cid in script_classes:
                assert kindbyte == 1, f"Source stored as type {kindbyte}"
                values = strings(data, pos, counts[cid])
                for i, script in enumerate(names[cid]):
                    if script in wanted:
                        values[i] = wanted[script]; done.add(script)
                body = data[:pos] + b"".join(struct.pack("<I", len(v)) + v for v in values)
                raw = kind + struct.pack("<III", 0, len(body), 0) + body
        out += raw
    missing = set(wanted) - done
    if missing:
        sys.exit(f"not in place, nothing written: {sorted(missing)}")
    PLACE.write_bytes(out)
    for name in sorted(wanted):
        print(name, len(wanted[name]), digest(wanted[name]))


main()
