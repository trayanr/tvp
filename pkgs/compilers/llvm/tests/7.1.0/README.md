These are three bounded installed checks for the LLVM 7.1.0 source era. CI owns
their compilation and execution; they do not run the full upstream test suite.

- `interfaces` checks the installed target inventory, public tool/header/library
  interfaces (all fourteen standard and four compatible experimental targets;
  the verified unfinished Nios2 experiment must be absent), enabled feature configuration and CMake SDK consumer. The latter
  forces the expensive-check shuffle zero-offset case on nested vectors and
  verifies sorted payloads. Both original intrinsic TableGen actions reproduce
  the complete installed tables byte for byte. It also runs
  the libxml2-backed manifest merger with the upstream inputs and assertions.
- `ghc-ir` assembles, optimizes, executes and compiles typed-pointer IR through
  the interfaces consumed by GHC 8.8. It preserves the exact upstream GHC calling
  convention test rather than substituting a modern IR fixture.
- `development` compiles both static and shared MCJIT and ORC v1 consumers,
  and exercises the libffi interpreter, Intel JIT listener, GNU linker plugin,
  authored Python 2 bitcode/disassembler bindings and authored Go bindings. The
  consumers use the installed SDK without downloading binding dependencies. The
  original installed ExceptionDemo runs its documented `2 3 7 -1` cases, with
  exact runtime catch/foreign-exception markers and both finally-block counts
  checked separately from the initial IR dump.

Each external compiler/tool command has a 120-second limit, except the CMake
consumer build (180 seconds) and Go consumer (300 seconds). Checks use the normal
`NIX_BUILD_CORES` budget. They preserve meaningful upstream behavior assertions.

The following fixtures are copied byte for byte from the official LLVM 7.1.0
core source archive and remain under its University of Illinois Open Source
License:

| Local fixture | Upstream source path |
| --- | --- |
| `ghc-cc64.ll` | `test/CodeGen/X86/ghc-cc64.ll` |
| `manifest/first.manifest` | `test/tools/llvm-mt/Inputs/test_manifest.manifest` |
| `manifest/second.manifest` | `test/tools/llvm-mt/Inputs/additional.manifest` |
| `manifest/merge.check` | `test/tools/llvm-mt/simple_merge.test` |

The GHC fixture SHA-256 is
`80b4c841a673cd6164a594c958ed2bf342ab114dabf09cf8a50f64bd9b901bf8`.
`python.py` retains the instruction bytes and expected disassembly from
`bindings/python/llvm/tests/test_disassembler.py` in that same source release.
