{ tvp, ... }:
let
  pname = "ghc-bootstrap";
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build.nix;
        patches = [
          {
            file = ./patches/0001-microhs-core-data.patch;
            reason = "Use real boxed MicroHs bytes, buffers, interning and mutable counters in explicit host branches while preserving native GHC implementations.";
          }
          {
            file = ./patches/0002-target-configuration.patch;
            reason = "Admit the explicitly declared MicroHs source host to original configure without claiming a GHC compiler or an intermediate-C bootstrap. Use the declared configuration shell for canonical platform helpers instead of an ambient /bin/sh.";
          }
          {
            file = ./patches/0003-hosted-algorithms.patch;
            reason = "Port primitive representation operations to the actual portable host interfaces, retain configured target limits and exact native floating bit patterns.";
          }
          {
            file = ./patches/0004-hosted-io-and-exceptions.patch;
            reason = "Preserve raw binary interface encoding, typed compiler exceptions, real signals and shell-free external commands; reject unsupported host RTS controls.";
          }
          {
            file = ./patches/0005-modern-monads.patch;
            reason = "Express the five compiler monads through modern Functor/Applicative and MonadFail while preserving their original sequencing and failure behavior.";
          }
          {
            file = ./patches/0006-configure-type-and-linker-probes.patch;
            reason = "Detect and include wchar.h in original type probes so wint_t is genuinely measured; compile a prototyped linker fixture with declared flags instead of falsely rejecting ld -x under modern C defaults.";
          }
          {
            file = ./patches/0007-portable-export-separators.patch;
            reason = "Remove empty export entries accepted by historical GHC but not the MicroHs host, preserving every exported identifier and source implementation.";
          }
          {
            file = ./patches/0008-explicit-io-block-layout.patch;
            reason = "Keep the original three TMPDIR actions in one explicit do block when legacy IO.try is routed to the longer typed IO.tryIOError identifier; preserve environment lookup, directory selection and exception fallback.";
          }
          {
            file = ./patches/0009-host-foreign-import-order.patch;
            reason = "Use the MicroHs host's safety-before-symbol foreign-import syntax for rawSystem while preserving its unsafe annotation, native branch, exact type and original argument-vector implementation.";
          }
          {
            file = ./patches/0010-explicit-composition-spacing.patch;
            reason = "Spell authored function composition with spaces so the MicroHs host does not select record-dot syntax, retaining the original functions, operators and native-only branches.";
          }
          {
            file = ./patches/0011-portable-cost-centre-pragmas.patch;
            reason = "Express the compiler's legacy self-profiling annotations as equivalent SCC pragmas, preserving labels and expressions for native GHC while the MicroHs host ignores unsupported cost-centre accounting.";
          }
          {
            file = ./patches/0012-coercion-operator-prelude-scope.patch;
            reason = "Select the original TcHsSyn coercion operator in its four typechecker consumers by hiding the modern Prelude operator only for the MicroHs host; retain genuine Functor uses and native compiler imports.";
          }
          {
            file = ./patches/0013-portable-import-separators.patch;
            reason = "Remove empty import entries accepted by historical GHC but not the MicroHs host, preserving every imported identifier, selection and qualification.";
          }
          {
            file = ./patches/0014-interface-exception-carrier.patch;
            reason = "Match the hosted interface reader's signature to the actual SomeException carrier returned by Panic.tryMost, preserving the native Exception signature and all recovery/rethrow behavior.";
          }
        ];
        deps = {
          microhs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Host the real GHC compiler with qualified source-built MicroHs 0.17, without an external Haskell compiler executable or generated compiler C seed.";
          } tvp.packages.microhs-bootstrap_0_17_0_0;
          cpphs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Use the source-built cpphs host frontend already qualified with MicroHs 0.17 and the authored GHC grammars.";
          } tvp.packages.cpphs_1_20_9;
          array = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Use the complete qualified MicroHs array source SDK, including IOUArray and ST arrays, before native GHC libraries exist.";
          } tvp.packages.array-mhs_0_5_8_1;
          containers = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Keep FastString interning and compiler graph structures on the qualified MicroHs containers source SDK.";
          } tvp.packages.containers-bootstrap_0_8_1;
          directory = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Use the complete source-hosted Directory module from the same GHC bundle and its checked native filesystem ABI.";
          } tvp.packages.ghc-directory-bootstrap_6_2_2;
          oldTime = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Share the exact source ClockTime type and native time provider selected by the qualified GHC Directory SDK.";
          } tvp.packages.old-time-bootstrap_1_1_1_0;
          oldLocale = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Share the qualified TimeLocale source provider used by the declared old-time SDK, avoiding mismatched module identities.";
          } tvp.packages.old-locale-bootstrap_1_0_0_7;
          happy = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Generate original GHC6.2.2 monadic grammars with portable Happy tables through the qualified 1.19 series.";
          } tvp.packages.happy_1_19_5;
          alex = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Regenerate the original Lexer.x with the qualified Alex 2.1 custom-input and user-state contract.";
          } tvp.packages.alex_2_1_0;
          genprimopcode = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Generate GHC6.2.2 primitive declarations and metadata with the generator from that exact verified source era.";
          } tvp.packages.genprimopcode_6_2_2;
        };
      };
      # The construction compiler uses its verified official GHC source bundle.
      releases."6.2.2" = "a0fe7eb8d447f25fbc616cdbce2bb4e03961a884c2c37969d1e23588b588a852";
    }
  ];
  family = tvp.lib.packages.mkFamily {
    inherit pname versionTable;
    source = tvp.lib.sources.archive {
      url = version: "https://downloads.haskell.org/~ghc/${version}/ghc-${version}-src.tar.bz2";
      discovery = {
        type = "directory-index";
        url = "https://downloads.haskell.org/~ghc/";
        pattern = ''href="[0-9]+\.[0-9]+(\.[0-9]+)*/"'';
        normalise =
          raw:
          let
            match = builtins.match ''href="([0-9]+\.[0-9]+(\.[0-9]+)*)/"'' raw;
          in
          if match == null then null else builtins.head match;
        include =
          version:
          builtins.match "[0-9]+\\.[0-9]+(\\.[0-9]{1,7})?" version != null
          && (
            builtins.compareVersions version "5" < 0
            || builtins.match "[0-9]+\\.[0-9]*[02468](\\.[0-9]{1,7})?" version != null
          );
        scope = "Stable GHC source-bundle versions, retaining pre-5 legacy numbering and excluding modern odd-minor development lines, date-stamped snapshots and labelled prereleases; component presence and build layout require qualification for each bundle.";
      };
    };
    tests = import ./tests/default.nix;
  };
  canonical = tvp.lib.packages.mkVersions family;
in
{
  recipes.${pname} = family;
  inherit canonical;
  inherit (family) instantiate;
  aliases = tvp.lib.packages.mkAliases { inherit pname versionTable canonical; };
}
