# Expat interfaces and profiles

The 2.9.0 and 2.11.0 release archives use the same CMake procedure. The default
UTF-8 shared library keeps DTD, general entities, XML namespaces, input context,
installed development metadata, `xmlwf`, and its manpage. The archives already
contain `doc/xmlwf.1`; `EXPAT_BUILD_DOCS=OFF` skips regenerating that file, not
installing it. No DocBook tool is required for these release sources.

Each registered release also has three independently selectable profiles:

| Selection | Callback characters | Library | Installed tools |
| --- | --- | --- | --- |
| `packages.expat_2_11_0` | UTF-8 `char` | shared `libexpat` | `xmlwf` and manpage |
| `packages.expat_2_11_0.variants.static` | UTF-8 `char` | static `libexpat` | `xmlwf` and manpage |
| `packages.expat_2_11_0.variants.utf16` | UTF-16 `unsigned short` | shared `libexpatw` | unsupported upstream |
| `packages.expat_2_11_0.variants.utf16-static` | UTF-16 `unsigned short` | static `libexpatw` | unsupported upstream |

Replace `2_11_0` with `2_9_0` for the older release. For example:

```sh
nix build .#expat_2_11_0.variants.utf16
```

UTF-16 consumers define `XML_UNICODE` before including `expat.h`. This is the
upstream header contract; neither its pkg-config file nor CMake target supplies
that definition. Both profiles still expose the `expat` pkg-config module and
`expat::expat` CMake target; their library operand selects `expatw`. Use
`pkg-config --static --cflags --libs expat` for a static consumer so private math
library requirements are included.

## Source and platform boundaries

- Both shared/static and UTF-8/UTF-16 interfaces retain DTD, general entities,
  namespaces and input context. Installed checks verify character width, native
  64-bit index width, namespace callbacks, context access and entity expansion.
- Upstream explicitly rejects `xmlwf`, examples and its test runner with
  `EXPAT_CHAR_TYPE=ushort`. Those are omitted only from UTF-16 profiles, which
  retain independent installed C/pkg-config and CMake consumers. The normal
  UTF-8 profiles keep their checkpoint-backed upstream test leaf.
- The alternative `wchar_t` interface requires a two-byte `wchar_t` and a matching
  libc built with `-fshort-wchar`. TVP's GNU/Linux base uses four-byte `wchar_t`;
  its `ushort` profiles provide the supported UTF-16 ABI instead.
- `EXPAT_ATTR_INFO` and `EXPAT_MIN_SIZE` are removed upstream and fail configure
  when enabled in both source versions. They are not missing TVP features.
- `EXPAT_LARGE_SIZE` is a deprecated index-ABI switch. The native GNU/Linux ABI
  already supplies 64-bit indices; the default is retained.
- Native GNU libc supplies the entropy interfaces. Windows-only entropy/runtime
  choices do not apply to this platform. Fuzzers and sanitizer instrumentation
  are developer harnesses, rather than installed library integrations; full
  upstream execution remains opt-in under `TESTING.md`.

The default package/artifact identities are retained. Profile additions do not
move consumer aliases. Compilation remains before the artifact split; relocation,
archive stripping and interface checks remain finalization operations.
