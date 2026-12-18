"""Read built ELF files after a failed GHC8.8 build; never execute them.

Probe locations come from CI551/552's kernel NX faults. They are historical
locations, not evidence that a later binary failed at the same address.
The recipe bounds this whole helper separately and preserves Make's status.
"""

import argparse
import bisect
import hashlib
import json
import os
from pathlib import Path
import select
import struct
import subprocess
import time


MARKER = "ghc-build-failure-diagnostics"
STATIC_ADDRESS = 0x5DC01C0
SHARED_OFFSET = 0xC2DA500


def symbols(nm, path, timeout=20, limit=64 * 1024 * 1024):
    """Bound both time and captured stdout/stderr from the declared nm."""
    process = subprocess.Popen(
        [str(nm), "-n", "--defined-only", str(path)],
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
        env={**os.environ, "LC_ALL": "C"},
    )
    output = bytearray()
    deadline = time.monotonic() + timeout
    try:
        while True:
            remaining = deadline - time.monotonic()
            if remaining <= 0 or not select.select(
                [process.stdout], [], [], max(0, remaining)
            )[0]:
                raise TimeoutError("nm exceeded its time limit")
            chunk = os.read(process.stdout.fileno(), min(65536, limit + 1 - len(output)))
            if not chunk:
                break
            output.extend(chunk)
            if len(output) > limit:
                raise ValueError("nm exceeded its output limit")
        status = process.wait(timeout=max(0.001, deadline - time.monotonic()))
        if status:
            raise ValueError("nm failed with status %d: %s" % (
                status, output[:2000].decode(errors="replace")))
    finally:
        if process.poll() is None:
            process.kill()
        process.wait()
        process.stdout.close()
    rows = []
    for line in output.decode(errors="replace").splitlines():
        fields = line.split(maxsplit=2)
        if len(fields) == 3:
            try:
                rows.append((int(fields[0], 16), fields[1], fields[2]))
            except ValueError:
                pass
    return sorted(rows)


def read_at(stream, offset, length):
    stream.seek(offset)
    data = stream.read(length)
    if len(data) != length:
        raise ValueError("truncated ELF at file offset %#x" % offset)
    return data


def load_segments(stream):
    header = read_at(stream, 0, 64)
    if header[:6] != b"\x7fELF\x02\x01":
        raise ValueError("expected a little-endian ELF64 file")
    fields = struct.unpack("<16sHHIQQQIHHHHHH", header)
    phoff, phsize, phcount = fields[5], fields[9], fields[10]
    if phsize != 56 or not 0 < phcount < 256:
        raise ValueError("unsupported ELF program-header table")
    segments = []
    for index in range(phcount):
        kind, flags, offset, address, _, filesz, memsz, _ = struct.unpack(
            "<IIQQQQQQ", read_at(stream, phoff + index * phsize, phsize))
        if kind == 1:
            segments.append({"offset": offset, "address": address,
                             "fileSize": filesz, "memorySize": memsz,
                             "flags": flags})
    return fields[1], segments


def symbol_record(row, address):
    return {"address": hex(row[0]), "type": row[1], "name": row[2],
            "distanceFromProbe": address - row[0]}


def inspect(path, nm, shared):
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
        elf_type, segments = load_segments(stream)
        rows = symbols(nm, path)
        addresses = [row[0] for row in rows]
        record = {"marker": MARKER, "path": str(path), "sha256": digest.hexdigest(),
                  "elfType": elf_type, "loadSegments": segments,
                  "definedSymbols": len(rows), "probeOrigin": "CI551/552 historical NX fault",
                  "probeKind": "file-offset" if shared else "virtual-address",
                  "probe": hex(SHARED_OFFSET if shared else STATIC_ADDRESS)}
        segment = next((s for s in segments if (
            s["offset"] <= SHARED_OFFSET < s["offset"] + s["fileSize"] if shared else
            s["address"] <= STATIC_ADDRESS < s["address"] + s["memorySize"])), None)
        if segment is None:
            record["probeStatus"] = "historical location is not mapped in this binary"
            return record
        address = (segment["address"] + SHARED_OFFSET - segment["offset"]
                   if shared else STATIC_ADDRESS)
        record.update({"probeStatus": "mapped historical location, not a new crash",
                       "virtualAddress": hex(address), "executable": bool(segment["flags"] & 1)})
        index = bisect.bisect_left(addresses, address)
        record["nearbySymbols"] = [symbol_record(row, address)
                                   for row in rows[max(0, index - 8):index + 8]]
        relative = address - segment["address"]
        if relative + 64 > segment["memorySize"]:
            raise ValueError("probe's eight words cross the mapped segment boundary")
        available = max(0, min(64, segment["fileSize"] - relative))
        raw = read_at(stream, segment["offset"] + relative, available) if available else b""
        raw += b"\0" * (64 - available)
        record["unrelocatedFileWords"] = []
        for offset, word in enumerate(struct.unpack("<8Q", raw)):
            nearest = bisect.bisect_right(addresses, word) - 1
            record["unrelocatedFileWords"].append({
                "byteOffset": offset * 8, "value": hex(word),
                "precedingSymbol": symbol_record(rows[nearest], word) if nearest >= 0 else None,
            })
        record["wordScope"] = "Build-file values before dynamic relocations; BSS is zero-filled."
        return record


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--nm", required=True, type=Path)
    parser.add_argument("--root", required=True, type=Path)
    args = parser.parse_args()
    targets = [(args.root / "inplace/lib/bin/ghc-stage2", False)]
    libraries = sorted((args.root / "compiler/stage2/build").glob("libHSghc-8.8.4*.so"))
    if len(libraries) > 2:
        print(json.dumps({"marker": MARKER, "error": "more than two stage2 compiler DSOs"}), flush=True)
        return 1
    targets.extend((path, True) for path in libraries)
    failed = False
    for path, shared in targets:
        try:
            record = inspect(path, args.nm, shared)
        except (OSError, ValueError, TimeoutError, subprocess.SubprocessError) as error:
            failed = True
            record = {"marker": MARKER, "path": str(path), "error": str(error)}
        print(json.dumps(record, sort_keys=True), flush=True)
    return int(failed)


if __name__ == "__main__":
    raise SystemExit(main())
