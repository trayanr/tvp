# Native GHC 6.2.2 rebuilds and fixed point

One complete builder rebuilds all220 original GHC6.2.2 compiler modules with
successive native GHC6.2.2 compilers. It follows Andrea Bedini's pinned
[native procedure](https://github.com/andreabedini/ghc-bootstrap/blob/5ae701d7bc208637aee225dfd11d606718cf218c/ghc622/nix/native.nix)
and [fixed-point comparison](https://github.com/andreabedini/ghc-bootstrap/blob/5ae701d7bc208637aee225dfd11d606718cf218c/ghc622/nix/fixpoint.nix).
[Attribution and retained BSD-3-Clause licensing](../../../bootstrap/haskell/README.md)
remain in the repository and every installed output. No Nixpkgs recipe is imported.

| Selection | Compiler used for the rebuild | Installed checks |
| --- | --- | --- |
| Canonical `ghc-self-bootstrap_6_2_2` | Native stage2; produces stage3 | All220 interfaces/C, native consumer, diagnostics |
| `variants.stage4.ghc-self-bootstrap_6_2_2` | Canonical stage3; produces stage4 | The same three checks, independently applied |
| `variants.stage5.ghc-self-bootstrap_6_2_2` | Stage4; produces stage5 | The same three checks, plus strict stage5-versus-stage4 emitted-C comparison |

The named stages use the same verified official source bundle, fresh authored
parser/lexer/primitive generation, original compiler flags, genuine CPP-aware
Make dependencies and the `NIX_BUILD_CORES` compiler-job budget. They retain the matching
complete147-module base and30-module Haskell98 libraries, vanilla unregisterised
RTS and GMP6.1.2. Native GHC's `-K50M` means50000000 bytes in this source era.
The [preserved stage3 documentation](stage3/README.md) records the complete
source/build/feature inventory. Each stage retains its own artifact and installed
checks; a changed build procedure requires fresh CI qualification.

Stage5 deliberately retains the full native executable, C/link procedure and
three native interface checks as stage4 does. The reference's emitted-C-only
stage5 is a smaller construction output; a separate reduced procedure is not
needed here.

The fixed-point check requires matching220-module manifests, exactly the
expected220 emitted-C paths in both installed trees, and byte-identical `.hc`
contents for every module. Missing, extra, empty or differing files fail.
It does not normalize generated code or require byte-identical compiler
binaries. Earlier native-stage differences do not establish or disprove this
final comparison. Passing construction builds alone does not establish a
fixed point: the separate installed check must pass in automatic CI.

Compilation and installation produce an artifact. Driver wrapping, RPATH
repair and output validation remain after the split. Canonical stage3 keeps
its original documentation input and production commands unchanged; the
stage4/stage5 profiles select this description explicitly. All profiles use
the same native installed assertions, with distinct result derivations.

The source-era x86_64 restrictions remain: NCG supports only i386/SPARC/PowerPC,
and the original GHCi loader rejects EM_X86_64 and lacks its relocations.
These are explicit minimal vanilla unregisterised construction profiles.
Compatible additional compiler/RTS ways and documentation tools, original
configure/build/install, later GHC eras and ShellCheck remain outstanding on
#491 and #473. The new fixed-point result remains unqualified until CI passes.
