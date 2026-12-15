{ pkgs, tvp, ... }:
let
  pname = "ghc";
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build-6.6.nix;
        deps = {
          bootGhc = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Build stage1 with the qualified original installed GHC6.2.2 (CI432); the original6.6 stage2 procedure establishes its registered target ABI.";
          } tvp.packages.ghc-installed-bootstrap_6_2_2;
          happy = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Regenerate the authored6.6 compiler/library grammars with native Happy1.16, including its qualified upstream EOF repair and complete template interfaces (CI436).";
          } tvp.packages.happy_1_16;
          alex = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Regenerate the6.6 authored lexical specifications using the qualified source-built Alex2.1 GHC backend matching this upstream source era.";
          } tvp.packages.alex_2_1_0;
          gmp = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Pre-GHC8 Integer/GC ownership needs GMP6.1.2 before lazy-zero limb allocation; retain the independently checked native source ladder ABI.";
          } tvp.packages.gmp_6_1_2;
          readline = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Use the historical Readline4.3 API expected by this GHC source era's native binding and interpreter.";
          } tvp.packages.readline_4_3;
          ncurses = tvp.packages.readline_4_3.tvp.declaredDependencies.ncurses;
          libx11 = tvp.packages.libx11_1;
          libxext = tvp.packages.libxext_1;
          libsm = tvp.packages.libsm_1;
          libice = tvp.packages.libice_1;
          xorgproto = tvp.packages.xorgproto;
        };
        opts = {
          profile = "registered";
          referenceRevision = "5ae701d7bc208637aee225dfd11d606718cf218c";
          referenceSource =
            (tvp.lib.sources.archive {
              url = "https://codeload.github.com/andreabedini/ghc-bootstrap/tar.gz/5ae701d7bc208637aee225dfd11d606718cf218c";
            })
              {
                version = "5ae701d7bc208637aee225dfd11d606718cf218c";
                sha256 = "1161ea13ec299d0e32e606fe0f07be30ad17d4934a0c3125f2b828951ea137aa";
              };
          extralibsSource =
            (tvp.lib.sources.archive {
              url = "https://downloads.haskell.org/~ghc/6.6/ghc-6.6-src-extralibs.tar.bz2";
            })
              {
                version = "6.6";
                sha256 = "1c811695d074c7560ca9bd7773523f817ccb57390044392a1ad92cf0079bea29";
              };
          sourcePatches = [
            ./patches/0001-configure-and-c-abi-6.6.patch
            ./patches/0002-process-providers-6.6.patch
            ./patches/0003-arrows-version-6.6.patch
            ./patches/0004-bundled-package-versions-6.6.patch
            ./patches/0005-modern-perl-assembly-drivers-6.6.patch
            ./patches/0006-x86_64-assembly-sizes-6.6.patch
            ./patches/0007-x86_64-function-folding-6.6.patch
            ./patches/0008-time-installed-headers-6.6.patch
            ./patches/0009-compat-child-signal-diagnostic-6.6.patch
            ./patches/0010-x86_64-generated-c-common-6.6.patch
            ./patches/0011-x86_64-plt32-relocation-6.6.patch
          ];
        };
      };
      releases."6.6" = "79b2a29136d56c8120a526188297603304dc80d3093cda76fde939df7d4dcc7e";
    }
    {
      def = {
        builder = ./build-6.10.4.nix;
        deps = {
          bootGhc = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Build the original GHC6.10.4 stage1/stage2 procedure with the source-built registered GHC6.6 qualified by signed CI453 evidence.";
          } tvp.packages.ghc_6_6;
          happy = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "All eight shipped core/extras GHC6.10.4 Happy parsers name1.18.4; use the complete native generator qualified by signed CI455, retaining strict source comparisons and explicit EOF comparison-data deltas.";
          } tvp.packages.happy_1_18_4;
          alex = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Qualified source-built Alex2.1 regenerates all four authored GHC6.10.4 lexers exactly after the existing line-pragma/blank-line normalization.";
          } tvp.packages.alex_2_1_0;
          gmp = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Preserve the pre-GHC8 Integer/GC limb ownership with the source-built GMP6.1.2 provider used by the qualified compiler ladder.";
          } tvp.packages.gmp_6_1_2;
          ncurses = tvp.packages.ncurses_6;
        };
        opts = {
          profile = "registered";
          referenceRevision = "5ae701d7bc208637aee225dfd11d606718cf218c";
          referenceSource =
            (tvp.lib.sources.archive {
              url = "https://codeload.github.com/andreabedini/ghc-bootstrap/tar.gz/5ae701d7bc208637aee225dfd11d606718cf218c";
            })
              {
                version = "5ae701d7bc208637aee225dfd11d606718cf218c";
                sha256 = "1161ea13ec299d0e32e606fe0f07be30ad17d4934a0c3125f2b828951ea137aa";
              };
          extralibsSource =
            (tvp.lib.sources.archive {
              url = "https://downloads.haskell.org/~ghc/6.10.4/ghc-6.10.4-src-extralibs.tar.bz2";
            })
              {
                version = "6.10.4";
                sha256 = "dcb7113104bfc2f864d7b6cf696a5192c817a3f93168e833b025ae4334b2c6df";
              };
          sourcePatches = [
            ./patches/6.10.4/0001-modern-gnu-toolchain.patch
            ./patches/6.10.4/0002-declared-process-shell.patch
            ./patches/6.10.4/0003-complete-original-build.patch
            ./patches/6.10.4/0004-debug-runtime-stack-register.patch
            ./patches/6.10.4/0005-propagate-recursive-make-errors.patch
            ./patches/6.10.4/0006-selector-evacuation-6.12.3-backport.patch
          ];
        };
      };
      releases."6.10.4" = "d66a8e52572f4ff819fe5c4e34c6dd1e84a7763e25c3fadcc222453c0bd8534d";
    }
    {
      def = {
        builder = ./build-6.12.3.nix;
        deps = {
          bootGhc = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Build the first ghc.mk source era with registered GHC6.10.4, qualified with both compiler profiles and all six installed checks by signed CI461.";
          } tvp.packages.ghc_6_10_4;
          happy = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "All six shipped GHC6.12.3 parsers name Happy1.18.4; its qualified EOF repair is recorded only as an exact comparison-data delta, with strict regeneration comparisons retained.";
          } tvp.packages.happy_1_18_4;
          alex = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Use the native Alex source era matching all four GHC6.12.3 shipped lexers; Alex2.1 produces different template code and cannot discharge the strict comparison.";
          } tvp.packages.alex_2_3_2;
          gmp = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "The integer-gmp0.2 ABI requires the pre-lazy-zero limb allocation behavior of GMP6.1.2; integer-simple uses its own separately selectable ABI.";
          } tvp.packages.gmp_6_1_2;
          ncurses = tvp.packages.ncurses_6;
          bfd = tvp.packages.binutils_2;
        };
        opts = {
          profile = "registered";
          integerLibrary = "integer-gmp";
          referenceRevision = "5ae701d7bc208637aee225dfd11d606718cf218c";
          referenceSource =
            (tvp.lib.sources.archive {
              url = "https://codeload.github.com/andreabedini/ghc-bootstrap/tar.gz/5ae701d7bc208637aee225dfd11d606718cf218c";
            })
              {
                version = "5ae701d7bc208637aee225dfd11d606718cf218c";
                sha256 = "1161ea13ec299d0e32e606fe0f07be30ad17d4934a0c3125f2b828951ea137aa";
              };
          sourcePatches = [
            ./patches/6.12.3/0001-modern-gnu-toolchain.patch
            ./patches/6.12.3/0002-declared-process-shell.patch
            ./patches/6.12.3/0003-complete-original-build.patch
            ./patches/6.12.3/0004-debug-runtime-stack-register.patch
            ./patches/6.12.3/0005-declared-bfd-debugging.patch
            ./patches/6.12.3/0006-shared-provider-linkage.patch
            ./patches/6.12.3/0007-fork-child-task-synchronization.patch
            ./patches/6.12.3/0008-profiled-compiler-prerequisites.patch
            ./patches/6.12.3/0009-integer-simple-shared-symbols.patch
            ./patches/6.12.3/0010-eventlog-thread-id-and-gc-start.patch
            ./patches/6.12.3/0011-cmm-way-suffixes.patch
          ];
        };
      };
      releases."6.12.3" = "6cbdbe415011f2c7d15e4d850758d8d393f70617b88cb3237d2c602bb60e5e68";
    }
    {
      def = {
        builder = ./build-7.4.2.nix;
        deps = {
          bootGhc = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Build the original GHC7.4.2 stage1/stage2 procedure with the source-built GHC6.12.3 qualified across both integer ABIs and compiler host profiles by signed CI471.";
          } tvp.packages.ghc_6_12_3;
          happy = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Strictly regenerate all six authored GHC7.4.2 parsers with Happy1.18.6, qualified by signed CI475 against the unchanged shipped comparison products.";
          } tvp.packages.happy_1_18_6;
          alex = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Strictly regenerate all four authored GHC7.4.2 lexers with Alex2.3.5, qualified by signed CI475.";
          } tvp.packages.alex_2_3_5;
          gmp = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Retain the pre-GHC8 integer-gmp limb ownership ABI of GMP6.1.2; integer-simple is a separately selectable compiler ABI.";
          } tvp.packages.gmp_6_1_2;
          ncurses = tvp.packages.ncurses_6;
          bfd = tvp.packages.binutils_2;
          llvm = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "GHC7.4 requires the original LLVM3.0 IR and calling convention10; SDK, GHC IR and installed tools are qualified by signed CI487.";
          } tvp.packages.llvm_3_0_0;
        };
        opts = {
          profile = "registered";
          integerLibrary = "integer-gmp";
          unregisterised = false;
          debuggedCompiler = true;
          compilerAssertions = true;
          referenceRevision = "5ae701d7bc208637aee225dfd11d606718cf218c";
          referenceSource =
            (tvp.lib.sources.archive {
              url = "https://codeload.github.com/andreabedini/ghc-bootstrap/tar.gz/5ae701d7bc208637aee225dfd11d606718cf218c";
            })
              {
                version = "5ae701d7bc208637aee225dfd11d606718cf218c";
                sha256 = "1161ea13ec299d0e32e606fe0f07be30ad17d4934a0c3125f2b828951ea137aa";
              };
          # Original optional repository names from the release's packages file.
          # Each immutable snapshot predates7.4.2 and fits its bundled Cabal bounds.
          extraSources = [
            {
              name = "dph";
              revision = "f6d5bc05241da9b12b97b7b457fb157693225b14";
              src = (tvp.lib.sources.archive { url = "https://codeload.github.com/ghc/packages-dph/tar.gz/f6d5bc05241da9b12b97b7b457fb157693225b14"; }) {
                version = "f6d5bc05241da9b12b97b7b457fb157693225b14";
                sha256 = "fc5855a6569dff7d2dfd2604ba648dcc12171a32fc404c811f8fdd9cfbb348d6";
              };
            }
            {
              name = "random";
              revision = "2d9439e81640bb0b0eab933354c8f961f34cffa3";
              src = (tvp.lib.sources.archive { url = "https://codeload.github.com/ghc/packages-random/tar.gz/2d9439e81640bb0b0eab933354c8f961f34cffa3"; }) {
                version = "2d9439e81640bb0b0eab933354c8f961f34cffa3";
                sha256 = "9fc26b5f8f61347f5d81730bc7af5c6b039928819f0588230b1dcc2a3d0196ee";
              };
            }
            {
              name = "primitive";
              revision = "75c3379b6d76e914cc3c7ffd290b6b1cad7ea3e6";
              src = (tvp.lib.sources.archive { url = "https://codeload.github.com/ghc/packages-primitive/tar.gz/75c3379b6d76e914cc3c7ffd290b6b1cad7ea3e6"; }) {
                version = "75c3379b6d76e914cc3c7ffd290b6b1cad7ea3e6";
                sha256 = "73f3e4426eb73f1d1a5221d2f4df9535f2aab71670b7f5fe77e98c73b36af07c";
              };
            }
            {
              name = "vector";
              revision = "e809bf548d6eb03d02e68ec274b74099e933e7d5";
              src = (tvp.lib.sources.archive { url = "https://codeload.github.com/ghc/packages-vector/tar.gz/e809bf548d6eb03d02e68ec274b74099e933e7d5"; }) {
                version = "e809bf548d6eb03d02e68ec274b74099e933e7d5";
                sha256 = "8fc518fb738545dc3633ac66c601e3bf30871cbbd1839db14d54b5c7c1acf74f";
              };
            }
            {
              name = "parallel";
              revision = "78b53f40f875cf1e5b8850111df9f6e63a8cb537";
              src = (tvp.lib.sources.archive { url = "https://codeload.github.com/ghc/packages-parallel/tar.gz/78b53f40f875cf1e5b8850111df9f6e63a8cb537"; }) {
                version = "78b53f40f875cf1e5b8850111df9f6e63a8cb537";
                sha256 = "666e3746a198757a124848a3f017fb87e593642221677c5d129d660a2f1c1888";
              };
            }
            {
              name = "stm";
              revision = "f3a4ab56195f943e149ccc14fbfe18c00d2fea70";
              src = (tvp.lib.sources.archive { url = "https://codeload.github.com/ghc/packages-stm/tar.gz/f3a4ab56195f943e149ccc14fbfe18c00d2fea70"; }) {
                version = "f3a4ab56195f943e149ccc14fbfe18c00d2fea70";
                sha256 = "3ea09c8c11a7e0ab3d6159ddecceb5a15eb11918b15c2246da0e16c386c96bff";
              };
            }
          ];
          sourcePatches = [
            ./patches/7.4.2/0001-modern-gnu-toolchain.patch
            ./patches/7.4.2/0002-declared-process-shell.patch
            ./patches/7.4.2/0003-complete-original-build.patch
            ./patches/7.4.2/0004-declared-bfd-debugging.patch
            ./patches/7.4.2/0005-shared-provider-linkage.patch
            ./patches/7.4.2/0006-fork-child-task-synchronization.patch
            ./patches/7.4.2/0007-integer-simple-shared-symbols.patch
            ./patches/7.4.2/0008-cmm-way-suffixes.patch
            ./patches/7.4.2/0009-declared-llvm-tools.patch
            ./patches/7.4.2/0010-optional-dph-profile-and-link-order.patch
            ./patches/7.4.2/0011-unix-libc-first-dlopen-shm.patch
            ./patches/7.4.2/0012-rts-bundled-libffi-link-path.patch
            ./patches/7.4.2/0013-dph-vectoriser-compatibility.patch
            ./patches/7.4.2/0014-dynamic-th-provider-ordering.patch
            ./patches/7.4.2/0015-dynamic-th-pic-default.patch
          ];
        };
      };
      releases."7.4.2" = "f2ee1289a33cc70539287129841acc7eaf16112bb60c59b5a6ee91887bfd836d";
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
        scope = "Stable official GHC source-bundle releases; each original configure/build/install procedure and bootstrap/compiler ABI requires qualification.";
      };
    };
    tests = import ./tests/default.nix;
  };
  canonical = tvp.lib.packages.mkVersions family;
  variants = tvp.lib.packages.mkVariants (
    family
    // {
      inherit pkgs;
      profiles.profiledCompiler = {
        base = family.versionTable."6.10.4".def.base;
        versions."6.10.4".opts.profile = "profiled-compiler";
        versions."6.12.3".opts.profile = "profiled-compiler";
        versions."7.4.2".opts.profile = "profiled-compiler";
      };
      profiles.integerSimple = {
        base = family.versionTable."6.12.3".def.base;
        versions."6.12.3".opts.integerLibrary = "integer-simple";
        versions."7.4.2".opts.integerLibrary = "integer-simple";
      };
      profiles.profiledCompilerIntegerSimple = {
        base = family.versionTable."6.12.3".def.base;
        versions."6.12.3".opts = {
          profile = "profiled-compiler";
          integerLibrary = "integer-simple";
        };
        versions."7.4.2".opts = {
          profile = "profiled-compiler";
          integerLibrary = "integer-simple";
        };
      };
      profiles.dynamicCompiler = {
        base = family.versionTable."7.4.2".def.base;
        versions."7.4.2".opts = {
          profile = "dynamic-compiler";
          unregisterised = false;
          integerLibrary = "integer-gmp";
        };
      };
      profiles.dynamicCompilerIntegerSimple = {
        base = family.versionTable."7.4.2".def.base;
        versions."7.4.2".opts = {
          profile = "dynamic-compiler";
          unregisterised = false;
          integerLibrary = "integer-simple";
        };
      };
      profiles.unregisterised = {
        base = family.versionTable."7.4.2".def.base;
        versions."7.4.2".opts = {
          profile = "registered";
          unregisterised = true;
          integerLibrary = "integer-gmp";
        };
      };
      profiles.unregisterisedIntegerSimple = {
        base = family.versionTable."7.4.2".def.base;
        versions."7.4.2".opts = {
          profile = "registered";
          unregisterised = true;
          integerLibrary = "integer-simple";
        };
      };
      profiles.unregisterisedProfiledCompiler = {
        base = family.versionTable."7.4.2".def.base;
        versions."7.4.2".opts = {
          profile = "profiled-compiler";
          unregisterised = true;
          integerLibrary = "integer-gmp";
        };
      };
      profiles.unregisterisedProfiledCompilerIntegerSimple = {
        base = family.versionTable."7.4.2".def.base;
        versions."7.4.2".opts = {
          profile = "profiled-compiler";
          unregisterised = true;
          integerLibrary = "integer-simple";
        };
      };
      profiles.unregisterisedDynamicCompiler = {
        base = family.versionTable."7.4.2".def.base;
        versions."7.4.2".opts = {
          profile = "dynamic-compiler";
          unregisterised = true;
          integerLibrary = "integer-gmp";
        };
      };
      profiles.unregisterisedDynamicCompilerIntegerSimple = {
        base = family.versionTable."7.4.2".def.base;
        versions."7.4.2".opts = {
          profile = "dynamic-compiler";
          unregisterised = true;
          integerLibrary = "integer-simple";
        };
      };
    }
  );
in
{
  recipes.${pname} = family;
  inherit canonical variants;
  inherit (family) instantiate;
  aliases = tvp.lib.packages.mkAliases { inherit pname versionTable canonical; };
}
