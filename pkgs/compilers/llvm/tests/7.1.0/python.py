"""Installed LLVM 7.1 Python 2 bindings: real bitcode and disassembly."""

import os
import sys

# This upstream binding prints every enumeration while importing llvm.core.
# Keep its initialization diagnostics separate from the consumer's result.
original_stdout = sys.stdout
with open(os.devnull, "w") as enumeration_output:
    try:
        sys.stdout = enumeration_output
        from llvm.bit_reader import parse_bitcode
        from llvm.core import MemoryBuffer
        from llvm.disassembler import Disassembler
    finally:
        sys.stdout = original_stdout

module = parse_bitcode(MemoryBuffer(filename=sys.argv[1]))
assert [function.name for function in module] == ["llvm71_lto_answer"]
module.target = "x86_64-pc-linux-gnu"
assert module.target == "x86_64-pc-linux-gnu"
module.print_module_to_file("python-roundtrip.ll")
with open("python-roundtrip.ll") as rendered:
    text = rendered.read()
assert "define i32 @llvm71_lto_answer()" in text
assert "ret i32 42" in text

# Exact instruction sequence and assertions from this release's authored
# bindings/python/llvm/tests/test_disassembler.py, not a newer binding API.
instructions = list(
    Disassembler("i686-apple-darwin9").get_instructions("\x67\xe3\x81\x01\xc7")
)
assert instructions == [(0, 3, "\tjcxz\t-127"), (3, 2, "\taddl\t%eax, %edi")]
print("llvm71-python-ok")
