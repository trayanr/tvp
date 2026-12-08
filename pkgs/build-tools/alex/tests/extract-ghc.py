import hashlib
import pathlib
import sys
import tarfile

source = pathlib.Path(sys.argv[1])
assert hashlib.sha256(source.read_bytes()).hexdigest() == "a0fe7eb8d447f25fbc616cdbce2bb4e03961a884c2c37969d1e23588b588a852"
with tarfile.open(source) as archive:
    # Read only the authored grammar. The archive's generated Lexer.hs never
    # participates in construction or this installed check.
    member = archive.getmember("ghc-6.2.2/ghc/compiler/parser/Lexer.x")
    assert member.isfile()
    data = archive.extractfile(member).read()
    assert b"alexScanUser exts inp sc" in data
    assert b"type AlexInput = (SrcLoc,StringBuffer)" in data
    pathlib.Path(sys.argv[2]).write_bytes(data)
