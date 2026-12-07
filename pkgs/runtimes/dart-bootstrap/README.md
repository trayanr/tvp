# Dart bootstrap SDK

This family retains complete official Linux x86_64 Dart SDK distributions with
explicit native/bytecode provenance. It supplies bootstrap compilers and
precompiled DevTools assets; the separately packaged source Dart SDK retains its
matched inputs. `dart-bootstrap-from-source` and `dart-devtools-from-source`
describe the source-bootstrap and web-asset prerequisites. Adding a binary SDK
release does not establish a source-built Dart toolchain for that release.

| Source era | Original files | Native host executables | Qualification |
| --- | --- | --- | --- |
| 3.13.0-103.1.beta | 1,034 | 8 | Exact retained source-build bootstrap; existing startup-smoke opt-out remains explicit. |
| 3.13.7 | 1,047 | 8 | Retained stable SDK/DevTools distribution. |
| 3.14.2 | 1,056 | 12 | Adds Dart CLI runtime/sanitizer siblings, runtime-service snapshots, a DevTools shader and WebSocket profiler data; no 3.13.7 paths removed. |

The archive root and complete unpack/install procedure are unchanged. The
artifact preserves every original SDK file. Finalization adapts only native
executables immediately under `bin` and `bin/utils`; the shared host repair is
shallow. ELF AOT snapshot containers under `bin/snapshots` have no interpreter or
dynamic dependencies and remain byte-identical data, alongside compiler
platforms, headers, libraries, symbols and DevTools web assets.

All native executables use the existing declared GNU/Linux runtime providers.
The maximum required GLIBC version is 2.18, within declared TVP glibc 2.39. No
native file duplicates another archive file, and no new external library is
needed. JIT/isolate/JSON execution, native AOT compilation, JavaScript and Wasm
compilers, pub, analysis/formatting tools, developer-service snapshots, FFI
headers, all standard libraries and complete precompiled DevTools remain
available. There are no source configure options or mutually exclusive build
ABIs in this prebuilt distribution.

Upstream's ASAN/MSAN/TSAN runtime siblings remain separately addressable installed
executables. Their ELF/runtime adaptation and presence are checked; sanitizer
sessions are not claimed. TLS uses the SDK's static secure-socket support. The
matching Linux source supports explicit root files, standard root locations and
compiled-in certificate fallback; no external OpenSSL library was omitted.
Network TLS transactions, browser/debugger sessions and external service
integration are outside the offline smoke qualification.

Installed checks retain exact version and small JIT/native-AOT assertions. The
bootstrap suite reuses the source SDK's existing tiny JavaScript, Wasm and
offline pub/analyzer assertions, bound to this exact package. Node.js is a
declared test provider for executing generated JavaScript; Wasm qualification
checks compiler output and its JavaScript loader, rather than a browser session.
The payload check streams original/archive/artifact hashes, requires identical
membership, verifies every final non-host file including snapshot ELF and
DevTools bytes, and checks all selected native host interpreters. These are
installed smoke checks, not full upstream regressions.
