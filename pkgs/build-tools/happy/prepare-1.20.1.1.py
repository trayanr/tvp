"""Verify the authored release and preprocess its parser templates."""

import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys


def verify_release(reference):
    agreement = {}
    for archived in sorted(reference.rglob("*")):
        if not archived.is_file():
            continue
        path = archived.relative_to(reference)
        if not path.is_file():
            continue
        authored = path.read_bytes()
        if authored != archived.read_bytes():
            raise ValueError(f"release sources disagree on {path}")
        agreement[str(path)] = hashlib.sha256(authored).hexdigest()

    if len(agreement) != 122:
        raise ValueError(f"expected 122 common authored release files, found {len(agreement)}")
    for name in ("Parser.hs", "AttrGrammarParser.hs"):
        parser = reference / "src" / name
        if "-- parser produced by Happy Version 1.20.0" not in parser.read_text():
            raise ValueError(f"unexpected Hackage parser provenance for {name}")
    Path("release-source-agreement.json").write_text(json.dumps(agreement, indent=2) + "\n")


def normalized(text):
    return [
        line for line in text.splitlines()
        if line.strip() and not re.fullmatch(r'\{-# LINE \d+ "[^"]*" #-\}', line)
    ]


def templates(cpphs, reference):
    # Match the release's gen-happy-sdist/Main.hs template procedure and add
    # the portable GLR debug suffix selected by ProduceGLRCode.
    ordinary = {
        "": (),
        "-ghc": ("GHC",),
        "-coerce": ("GHC", "COERCE"),
        "-arrays": ("ARRAY",),
        "-arrays-ghc": ("ARRAY", "GHC"),
        "-arrays-coerce": ("ARRAY", "GHC", "COERCE"),
        "-arrays-debug": ("ARRAY", "DEBUG"),
        "-arrays-ghc-debug": ("ARRAY", "GHC", "DEBUG"),
        "-arrays-coerce-debug": ("ARRAY", "GHC", "COERCE", "DEBUG"),
    }
    glr = {
        "": (),
        "-ghc": ("GHC",),
        "-ghc-debug": ("GHC", "DEBUG"),
        "-debug": ("DEBUG",),
    }
    matrix = [
        *(("GenericTemplate.hs", f"HappyTemplate{suffix}", flags) for suffix, flags in ordinary.items()),
        ("GLR_Base.hs", "GLR_Base", ()),
        *(("GLR_Lib.hs", f"GLR_Lib{suffix}", flags) for suffix, flags in glr.items()),
    ]
    Path("data").mkdir()
    agreement = {}
    for source, name, flags in matrix:
        target = Path("data") / name
        subprocess.run(
            [cpphs, "--linepragma", *(f"-DHAPPY_{flag}=1" for flag in flags),
             f"templates/{source}", f"-O{target}"],
            check=True,
            timeout=60,
        )
        generated = target.read_text()
        if not generated:
            raise ValueError(f"empty template {name}")
        upstream = name != "GLR_Lib-debug"
        if upstream and normalized(generated) != normalized((reference / target).read_text()):
            raise ValueError(f"generated template differs from the release: {name}")
        agreement[name] = {
            "sha256": hashlib.sha256(target.read_bytes()).hexdigest(),
            "matchesHackage": upstream,
        }
    Path("template-agreement.json").write_text(json.dumps(agreement, indent=2) + "\n")


if __name__ == "__main__":
    reference = Path(".hackage-reference")
    verify_release(reference)
    templates(sys.argv[1], reference)
