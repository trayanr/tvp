# Native mtl 2.2.2 for GHC 8.0.2

This is the registered native GHC library needed by Happy1.19.12 on the
GHC8.8.4 source route (#504, #501, #491, primary #473). The existing
mtl-bootstrap2.3.2 MicroHs source-module profile remains independently usable.
Only this directly needed native release is added; #504 retains broader releases
and compiler profiles. Neither the held Haskell draft nor the queue claim is
finished by this prerequisite.

Official archive:
https://hackage.haskell.org/package/mtl-2.2.2/mtl-2.2.2.tar.gz,
16,966 bytes, SHA256
`8803f48a8ed33296c3a3272f448198737a287ec31baa901af09e2118c829bef6`,
independently matched against all-cabal-hashes. All22 library modules are authored
Haskell source. There are no generated source products, FFI components, flags,
executables, test suites, benchmarks or optional dependencies in this release.
The original unmodified package supports base<5 and transformers>=0.4<0.6 and
explicitly lists GHC8.0.2 as tested. Its actual bundled base4.9.1.0 and
transformers0.5.2.0 satisfy those bounds. Earlier mtl2.2.1 requires transformers0.4;
its bounds are not relaxed to fit the newer compiler.

| Upstream interface | Installed coverage |
| --- | --- |
| Monad classes and facades | All22 Cont, Error, Except, Identity, List, Reader, State, Writer, RWS and Trans modules. |
| Effects | Reader scope, lazy/strict State, Writer and RWS, transformer lifting, errors and continuations; retain original legacy ErrorT and ListT. |
| Language contract | Original Haskell2010 and Safe Haskell library defaults; source pragmas and native GHC8 warning flags preserved. |
| Native libraries | Vanilla/static, profiling/static, dynamic and profiled dynamic interfaces and libraries; GHCi relocation library. |
| Documentation | Haddock HTML and binary interface, Hoogle text and highlighted linked source using Haddock2.17's builtin renderer. No HsColour dependency is needed for this interface. |
| Source and licensing | Authored module tree, original Setup/cabal, module inventory and SHA256 manifest, README/changelog, BSD3 license and this recipe record. |

The release's original Setup/Cabal1.24 builds vanilla, profiling and shared ways.
Cabal1.24 has no combined profiled/shared branch. The recipe builds that fourth
way explicitly with the same22 sources, generated dependency-version macros,
Safe language contract, exact unit/dependency identities and exported-function
profiling. Its `.p_dyn_hi` interfaces and `libHSmtl-2.2.2_p-ghc8.0.2.so` match the
qualified compiler's corresponding base/transformers ways. Both Cabal and direct
GHC module compilation use NIX_BUILD_CORES.

Compilation, documentation and original Cabal registration generation belong to
the artifact. Finalization copies it, relocates the private package database,
repairs shared-library runtime paths and recaches/checks only that private DB.
The compiler's global and user databases are never registered into. Both the
exact native GHC provider and matching GMP6.3.0 remain declared dependencies.

Consumers use the matching compiler and the installed private database:

```sh
ghc -no-user-package-db -package-db <mtl>/lib/ghc-8.0.2/package.conf.d \
  -package mtl Main.hs -o consumer
```

Three bounded installed suites check registration, all module/library ways and
documentation, then compile and run small class/effect consumers in all four
ways. Their assertions include Happy's Writer, ExceptT and ReaderT interfaces.
No full upstream regression suite is declared or run.
