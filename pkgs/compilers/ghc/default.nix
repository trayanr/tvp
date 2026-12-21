{ pkgs, tvp, ... }:
let
  pname = "ghc";
  # This source era predates GCC16's stricter diagnostic-counter warnings.
  # Original failing snippets pass with this existing source-owned full base.
  ghc802Base = tvp.bases.gcc_9.full;
  # The8.8 source era uses the same complete, qualified native GCC9 ABI.
  ghc884Base = tvp.bases.gcc_9.full;
  ghc902Base = tvp.bases.gcc_9.full;
  ghc948Base = tvp.bases.gcc_9.full;
  ghc912Base = tvp.bases.gcc_9.full;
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
              src =
                (tvp.lib.sources.archive {
                  url = "https://codeload.github.com/ghc/packages-dph/tar.gz/f6d5bc05241da9b12b97b7b457fb157693225b14";
                })
                  {
                    version = "f6d5bc05241da9b12b97b7b457fb157693225b14";
                    sha256 = "fc5855a6569dff7d2dfd2604ba648dcc12171a32fc404c811f8fdd9cfbb348d6";
                  };
            }
            {
              name = "random";
              revision = "2d9439e81640bb0b0eab933354c8f961f34cffa3";
              src =
                (tvp.lib.sources.archive {
                  url = "https://codeload.github.com/ghc/packages-random/tar.gz/2d9439e81640bb0b0eab933354c8f961f34cffa3";
                })
                  {
                    version = "2d9439e81640bb0b0eab933354c8f961f34cffa3";
                    sha256 = "9fc26b5f8f61347f5d81730bc7af5c6b039928819f0588230b1dcc2a3d0196ee";
                  };
            }
            {
              name = "primitive";
              revision = "75c3379b6d76e914cc3c7ffd290b6b1cad7ea3e6";
              src =
                (tvp.lib.sources.archive {
                  url = "https://codeload.github.com/ghc/packages-primitive/tar.gz/75c3379b6d76e914cc3c7ffd290b6b1cad7ea3e6";
                })
                  {
                    version = "75c3379b6d76e914cc3c7ffd290b6b1cad7ea3e6";
                    sha256 = "73f3e4426eb73f1d1a5221d2f4df9535f2aab71670b7f5fe77e98c73b36af07c";
                  };
            }
            {
              name = "vector";
              revision = "e809bf548d6eb03d02e68ec274b74099e933e7d5";
              src =
                (tvp.lib.sources.archive {
                  url = "https://codeload.github.com/ghc/packages-vector/tar.gz/e809bf548d6eb03d02e68ec274b74099e933e7d5";
                })
                  {
                    version = "e809bf548d6eb03d02e68ec274b74099e933e7d5";
                    sha256 = "8fc518fb738545dc3633ac66c601e3bf30871cbbd1839db14d54b5c7c1acf74f";
                  };
            }
            {
              name = "parallel";
              revision = "78b53f40f875cf1e5b8850111df9f6e63a8cb537";
              src =
                (tvp.lib.sources.archive {
                  url = "https://codeload.github.com/ghc/packages-parallel/tar.gz/78b53f40f875cf1e5b8850111df9f6e63a8cb537";
                })
                  {
                    version = "78b53f40f875cf1e5b8850111df9f6e63a8cb537";
                    sha256 = "666e3746a198757a124848a3f017fb87e593642221677c5d129d660a2f1c1888";
                  };
            }
            {
              name = "stm";
              revision = "f3a4ab56195f943e149ccc14fbfe18c00d2fea70";
              src =
                (tvp.lib.sources.archive {
                  url = "https://codeload.github.com/ghc/packages-stm/tar.gz/f3a4ab56195f943e149ccc14fbfe18c00d2fea70";
                })
                  {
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
    {
      def = {
        builder = ./build-7.8.4.nix;
        deps = {
          bootGhc = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Build GHC7.8.4 with the full source-built GHC7.4.2, qualified across twelve host/registration/Integer profiles by signed CI495.";
          } tvp.packages.ghc_7_4_2;
          happy = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "All five GHC7.8.4 parser products require Happy1.19.4 with its upstream Applicative repair; exact pristine regeneration and native consumers are qualified by signed CI500.";
          } tvp.packages.happy_1_19_4;
          alex = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Native Alex3.1.3 reproduces all three pristine GHC7.8.4 lexers with upstream per-target encoding flags, qualified by signed CI498.";
          } tvp.packages.alex_3_1_3;
          gmp = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Retain the historical Integer/RTS ownership ABI of GMP6.1.2; integer-simple remains a separately selectable compiler ABI.";
          } tvp.packages.gmp_6_1_2;
          ncurses = tvp.packages.ncurses_6;
          bfd = tvp.packages.binutils_2;
          llvm = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "GHC7.8 supports LLVM2.8-3.4 and defaults to3.0; use the complete LLVM3.0 SDK/tools qualified by signed CI487.";
          } tvp.packages.llvm_3_0_0;
        };
        opts = {
          profile = "dynamic-compiler";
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
          # Exact release gitlinks where present, otherwise the release-era
          # optional-repository tags named by upstream's packages manifest.
          extraSources = [
            {
              name = "parallel";
              revision = "c4863d925c446ba5416aeed6a11012f2e978686e";
              src =
                (tvp.lib.sources.archive {
                  url = "https://codeload.github.com/ghc/packages-parallel/tar.gz/c4863d925c446ba5416aeed6a11012f2e978686e";
                })
                  {
                    version = "c4863d925c446ba5416aeed6a11012f2e978686e";
                    sha256 = "8703b728dfb854ceb01426508b5e281f4689acfdcdf5c395c2f4f1be9c235e62";
                  };
            }
            {
              name = "stm";
              revision = "b5cb4c462e008c666631c14435df0dd90fb20517";
              src =
                (tvp.lib.sources.archive {
                  url = "https://codeload.github.com/ghc/packages-stm/tar.gz/b5cb4c462e008c666631c14435df0dd90fb20517";
                })
                  {
                    version = "b5cb4c462e008c666631c14435df0dd90fb20517";
                    sha256 = "7dc329a560d79412884a6b784ebaab35fdc1332002f0109a61ef1262a5b8e1e7";
                  };
            }
            {
              name = "random";
              revision = "180aa65507d5b7c63d9f438ff908774bafc88d0d";
              src =
                (tvp.lib.sources.archive {
                  url = "https://codeload.github.com/haskell/random/tar.gz/180aa65507d5b7c63d9f438ff908774bafc88d0d";
                })
                  {
                    version = "180aa65507d5b7c63d9f438ff908774bafc88d0d";
                    sha256 = "73fe99d568b2202b3812ce137092c72a5ad9c80c3501a3fe9af19a6716239e83";
                  };
            }
            {
              name = "primitive";
              revision = "be63ee15d961dc1b08bc8853b9ff97708551ef36";
              src =
                (tvp.lib.sources.archive {
                  url = "https://codeload.github.com/haskell/primitive/tar.gz/be63ee15d961dc1b08bc8853b9ff97708551ef36";
                })
                  {
                    version = "be63ee15d961dc1b08bc8853b9ff97708551ef36";
                    sha256 = "e1f263a2d503e2da777d6bca085bb9798d89ec4a4ce872a76cb50cc88b5d8738";
                  };
            }
            {
              name = "vector";
              revision = "9baab444a57c4a225ee247fea27187d1892d90bf";
              src =
                (tvp.lib.sources.archive {
                  url = "https://codeload.github.com/haskell/vector/tar.gz/9baab444a57c4a225ee247fea27187d1892d90bf";
                })
                  {
                    version = "9baab444a57c4a225ee247fea27187d1892d90bf";
                    sha256 = "8b5adf930304098dc6a1efaa6828ddd1c06210c77924615a93ebd78a497814f1";
                  };
            }
            {
              name = "dph";
              revision = "556e09cdc9f8e1cc22dd10b703c97d0e228b483d";
              src =
                (tvp.lib.sources.archive {
                  url = "https://codeload.github.com/ghc/packages-dph/tar.gz/556e09cdc9f8e1cc22dd10b703c97d0e228b483d";
                })
                  {
                    version = "556e09cdc9f8e1cc22dd10b703c97d0e228b483d";
                    sha256 = "c17620844810c893bbadc3cf354f68659d48d6c47b4f5b5b7c3233ec2849cf4c";
                  };
            }
          ];
        };
      };
      releases."7.8.4" = "c319cd94adb284177ed0e6d21546ed0b900ad84b86b87c06a99eac35152982c4";
    }
    {
      def = {
        builder = ./build-8.0.2.nix;
        base = ghc802Base;
        deps = {
          bootGhc = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "The complete GHC8.0.2 source era requires GHC7.8 or later; source-built GHC7.8.4 is qualified by signed CI513 and reused without changing its output.";
          } tvp.packages.ghc_7_8_4;
          happy = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Happy1.19.5 exactly regenerates all four GHC8.0.2 parsers using caller-local templates preprocessed by GHC7.8.4 with the original Setup CPP defines; canonical generator templates remain unchanged.";
          } tvp.packages.happy_1_19_5;
          alex = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Alex3.1.3 exactly regenerates all three pristine GHC8.0.2 lexers: compiler scanners use Latin1; genprimopcode retains UTF8.";
          } tvp.packages.alex_3_1_3;
          # GHC8 integer-gmp operates on limbs; the older lazy-mpz ownership
          # restriction no longer applies to this source era.
          gmp = tvp.packages.gmp_6;
          ncurses = tvp.packages.ncurses_6;
          bfd = tvp.packages.binutils_2;
          llvm = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "GHC8.0.2 compiler/llvmGen/LlvmCodeGen/Base.hs supports LLVM3.7. Use the complete native LLVM3.7.1 SDK/backend qualified by signed CI519.";
          } tvp.packages.llvm_3_7_1;
        };
        opts = {
          profile = "dynamic-compiler";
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
          # Exact official ghc-8.0.2-release optional repository gitlinks.
          extraSources = [
            {
              name = "parallel";
              revision = "dbb8d9e36276f1ced95c8761ddbc3b157742bd34";
              src =
                (tvp.lib.sources.archive {
                  url = "https://codeload.github.com/ghc/packages-parallel/tar.gz/dbb8d9e36276f1ced95c8761ddbc3b157742bd34";
                })
                  {
                    version = "dbb8d9e36276f1ced95c8761ddbc3b157742bd34";
                    sha256 = "596970b953bcd760a69a9859afa6217b3dcfce8171d4a4736d681f18f01b5cc2";
                  };
            }
            {
              name = "stm";
              revision = "844f84c21f94282187f35a6684d3c3c9f32cf2df";
              src =
                (tvp.lib.sources.archive {
                  url = "https://codeload.github.com/ghc/packages-stm/tar.gz/844f84c21f94282187f35a6684d3c3c9f32cf2df";
                })
                  {
                    version = "844f84c21f94282187f35a6684d3c3c9f32cf2df";
                    sha256 = "8844b531c200e63e4bcbb67913193886aae38cb08ffb9b18fbca7524191c6b22";
                  };
            }
            {
              name = "random";
              revision = "cfdfe6f09ad414fde5b855cc5f90207533413241";
              src =
                (tvp.lib.sources.archive {
                  url = "https://codeload.github.com/haskell/random/tar.gz/cfdfe6f09ad414fde5b855cc5f90207533413241";
                })
                  {
                    version = "cfdfe6f09ad414fde5b855cc5f90207533413241";
                    sha256 = "d36848d7b33d190c24e501e7403ff7311149e50365c11fd0483c0056d7c8b220";
                  };
            }
            {
              name = "primitive";
              revision = "1af89788d5c9ab7a0a93ff6764e1770e6c80d957";
              src =
                (tvp.lib.sources.archive {
                  url = "https://codeload.github.com/haskell/primitive/tar.gz/1af89788d5c9ab7a0a93ff6764e1770e6c80d957";
                })
                  {
                    version = "1af89788d5c9ab7a0a93ff6764e1770e6c80d957";
                    sha256 = "2fb1569f37fa1fafa8afdbe6ac8c589a0b9b7f34d1b3922cc9ce18f33925e500";
                  };
            }
            {
              name = "vector";
              revision = "6c17dd6fadc5e7e3e09f7892380ce1339f296efd";
              src =
                (tvp.lib.sources.archive {
                  url = "https://codeload.github.com/haskell/vector/tar.gz/6c17dd6fadc5e7e3e09f7892380ce1339f296efd";
                })
                  {
                    version = "6c17dd6fadc5e7e3e09f7892380ce1339f296efd";
                    sha256 = "a333d51ee661e668cbc88b89163707933a86c0953e7ac3c07cf9dd0c03da8921";
                  };
            }
          ];
        };
      };
      releases."8.0.2" = "11625453e1d0686b3fa6739988f70ecac836cadc30b9f0c8b49ef9091d6118b1";
    }
    {
      def = {
        builder = ./build-8.8.4.nix;
        base = ghc884Base;
        deps = {
          bootGhc = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "The authored ghc88 procedure at5ae701d7 permits qualified source-built GHC8.0.2 through explicit bootstrap compatibility patches; no external binary seed.";
          } tvp.packages.ghc_8_0_2;
          bootMtl = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "GHC8.8 stage0 requires mtl; native mtl2.2.2 has the qualified GHC8.0.2 ABI (CI533), and belongs only to an isolated build-host package database.";
          } tvp.packages.mtl_2_2_2;
          happy = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Native Happy1.19.12 reproduces GHC8.8.4 shipped parsers in the strict comparisons qualified by CI536.";
          } tvp.packages.happy_1_19_12;
          alex = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Native Alex3.2.5 reproduces GHC8.8.4 shipped scanners in the strict comparisons qualified by CI537.";
          } tvp.packages.alex_3_2_5;
          gmp = tvp.packages.gmp_6;
          ncurses = tvp.packages.ncurses_6;
          bfd = tvp.packages.binutils_2;
          llvm = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "GHC8.8 configure requests LLVMmajor7; use the complete native LLVM7.1 SDK/backend qualified by exact-head signed CI547.";
          } tvp.packages.llvm_7_1_0;
          numactl = tvp.packages.numactl_2;
        };
        opts = {
          profile = "dynamic-compiler";
          integerLibrary = "integer-gmp";
          unregisterised = false;
          debuggedCompiler = true;
          compilerAssertions = true;
          splitSections = true;
          splitObjects = false;
          # Missing Haskell network2.6 and remote proxy compatibility are #612.
          networkSource = null;
          referenceRevision = "5ae701d7bc208637aee225dfd11d606718cf218c";
          referenceSource =
            (tvp.lib.sources.archive {
              url = "https://codeload.github.com/andreabedini/ghc-bootstrap/tar.gz/5ae701d7bc208637aee225dfd11d606718cf218c";
            })
              {
                version = "5ae701d7bc208637aee225dfd11d606718cf218c";
                sha256 = "1161ea13ec299d0e32e606fe0f07be30ad17d4934a0c3125f2b828951ea137aa";
              };
          # Exact parallel gitlink in official ghc8.8.4 commit6cf8f835267581d551ca6695b3b02c34797e2cf4.
          extraSources = [
            {
              name = "parallel";
              revision = "4a04f41b7e2857ab8a09bcb8ed0b346516b0c817";
              src =
                (tvp.lib.sources.archive {
                  url = "https://codeload.github.com/ghc/packages-parallel/tar.gz/4a04f41b7e2857ab8a09bcb8ed0b346516b0c817";
                })
                  {
                    version = "4a04f41b7e2857ab8a09bcb8ed0b346516b0c817";
                    sha256 = "d6c4b0c7ba4ac2fe87e96cf922fc4a3994a1416dc6ac3cb1092799470c836de8";
                  };
            }
          ];
        };
      };
      releases."8.8.4" = "f0505e38b2235ff9f1090b51f44d6c8efd371068e5a6bb42a2a6d8b67b5ffc2d";
    }
    {
      def = {
        builder = ./build-9.0.2.nix;
        base = ghc902Base;
        deps = {
          bootGhc = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "The original 9.0.2 configure requires GHC 8.8 or later; source-built 8.8.4 was qualified by CI559.";
          } tvp.packages.ghc_8_8_4;
          happy = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "The four generated parsers in the official GHC 9.0.2 source archive identify Happy 1.19.12; use that verified source-built generator for the release Make rules.";
          } tvp.packages.happy_1_19_12;
          alex = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Use the source-built Alex 3.2.5 qualified in CI559 for the Make lexer rules without introducing an external bootstrap executable.";
          } tvp.packages.alex_3_2_5;
          gmp = tvp.packages.gmp_6;
          ncurses = tvp.packages.ncurses_6;
          numactl = tvp.packages.numactl_2;
          bfd = tvp.packages.binutils_2;
          ffi = tvp.packages.libffi_3;
          llvm = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "GHC 9.0.2 configure supports LLVM majors 9 through 12.";
          } tvp.packages.llvm_11_1_0;
        };
      };
      releases."9.0.2" = "140e42b96346322d1a39eb17602bcdc76e292028ad4a69286b230bab188a9197";
    }
    {
      def = {
        builder = ./build-9.4.8.nix;
        base = ghc948Base;
        deps = {
          bootGhc = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "The release's Make procedure requires a GHC 9.0 bootstrap compiler to build its in-tree ghc-cabal; source-built 9.0.2 was qualified by CI568.";
          } tvp.packages.ghc_9_0_2;
          alex = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "GHC 9.4.8's genprimopcode and compiler Cabal metadata require Alex >=3.2.6. Use the source-built 3.2.7.4 within the configure-supported 3.x range.";
          } tvp.packages.alex_3_2_7_4;
          happy = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "GHC 9.4.8's genprimopcode, compiler and HPC Cabal metadata require Happy >=1.20.0. Use the source-built 1.20.1.1 within the configure-supported 1.20.x range.";
          } tvp.packages.happy_1_20_1_1;
          gmp = tvp.packages.gmp_6;
          ncurses = tvp.packages.ncurses_6;
          numactl = tvp.packages.numactl_2;
          bfd = tvp.packages.binutils_2;
          ffi = tvp.packages.libffi_3;
          llvm = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "GHC 9.4.8 configure accepts LLVM majors 10 through 14. LLVM 11.1.0 is a source-built complete SDK with matching opt, llc and clang.";
          } tvp.packages.llvm_11_1_0;
        };
      };
      releases."9.4.8" = "0bf407eb67fe3e3c24b0f4c8dea8cb63e07f63ca0f76cf2058565143507ab85e";
    }
    {
      def = {
        builder = ./build-9.12.4.nix;
        base = ghc912Base;
        deps = {
          bootGhc = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "The pinned offline Hadrian plan and base 4.17 compatibility patches let verified source-built GHC 9.4.8 bootstrap GHC 9.12.4.";
          } tvp.packages.ghc_9_4_8;
          alex = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Regenerate the authored lexers using the native Alex 3.2.7.4 within the release's supported Alex range, qualified by CI573.";
          } tvp.packages.alex_3_2_7_4;
          happy = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Use the source-built Happy 1.20.1.1 identified by the shipped parser sources and qualified by CI573.";
          } tvp.packages.happy_1_20_1_1;
          gmp = tvp.packages.gmp_6;
          ncurses = tvp.packages.ncurses_6;
          numactl = tvp.packages.numactl_2;
          bfd = tvp.packages.binutils_2;
          ffi = tvp.packages.libffi_3;
          zstd = tvp.packages.zstd_1;
          llvm = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "GHC 9.12.4 supports LLVM 13 through 19. LLVM 14.0.6 supplies matching native opt, llc and clang.";
          } tvp.packages.llvm_14_0_6;
          autoconf = tvp.packages.autoconf;
          automake = tvp.packages.automake;
          m4 = tvp.packages.m4;
          localeData = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Use glibc 2.39 locale data matching the GCC 9 base so Happy can read the UTF-8 GHC grammar in the sandbox.";
          } tvp.packages.glibc_2_39;
        };
      };
      releases."9.12.4" = "02d1ee5080acf00e135b93b238f09015b06ff27254cde59669cf57c42c2bee43";
    }
    {
      def = {
        builder = ./build-9.12.4.nix;
        base = ghc912Base;
        opts = {
          bootstrapVersion = "9.12.4";
          bootstrapPlan = ./hadrian/plan-bootstrap-9_12_4.json;
          bignumRegistration = "ghc-internal-9.1402.0";
          textSimdutf = true;
        };
        deps = {
          bootGhc = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "GHC 9.14.2 ships an offline Hadrian plan for GHC 9.12.4, qualified from source by CI576.";
          } tvp.packages.ghc_9_12_4;
          alex = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Regenerate the authored lexers using the native Alex 3.2.7.4 within the release's supported Alex range, qualified by CI573.";
          } tvp.packages.alex_3_2_7_4;
          happy = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Use the source-built Happy 1.20.1.1 identified by the shipped parser sources and qualified by CI573.";
          } tvp.packages.happy_1_20_1_1;
          gmp = tvp.packages.gmp_6;
          ncurses = tvp.packages.ncurses_6;
          numactl = tvp.packages.numactl_2;
          bfd = tvp.packages.binutils_2;
          ffi = tvp.packages.libffi_3;
          zstd = tvp.packages.zstd_1;
          llvm = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "GHC 9.14.2 supports LLVM 13 through 23. LLVM 14.0.6 supplies matching native opt, llc and clang.";
          } tvp.packages.llvm_14_0_6;
          autoconf = tvp.packages.autoconf;
          automake = tvp.packages.automake;
          m4 = tvp.packages.m4;
          localeData = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Use glibc 2.39 locale data matching the GCC 9 base so Happy can read the UTF-8 GHC grammar in the sandbox.";
          } tvp.packages.glibc_2_39;
        };
      };
      releases."9.14.2" = "1cefc8d44479043590e2a1d6d7693f71ba6a77fa99df0e0530717a0fe370c7b4";
    }
  ];
  family = tvp.lib.packages.mkFamily {
    inherit pname versionTable;
    source = tvp.lib.sources.archive {
      url =
        version:
        "https://downloads.haskell.org/~ghc/${version}/ghc-${version}-src.tar.${
          if
            builtins.elem version [
              "7.8.4"
              "8.0.2"
              "8.8.4"
              "9.0.2"
              "9.4.8"
              "9.12.4"
              "9.14.2"
            ]
          then
            "xz"
          else
            "bz2"
        }";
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
  familyVariants = tvp.lib.packages.mkVariants (
    family
    // {
      inherit pkgs;
      profiles.nativeBignum = {
        base = ghc902Base;
        versions."9.0.2".opts.backend = "native";
        versions."9.4.8".opts.backend = "native";
        versions."9.12.4".opts.backend = "native";
        versions."9.14.2".opts.backend = "native";
      };
      profiles.libffiAdjustors = {
        base = ghc948Base;
        versions."9.4.8".opts.libffiAdjustors = true;
        versions."9.12.4".opts.libffiAdjustors = true;
        versions."9.14.2".opts.libffiAdjustors = true;
      };
      profiles.splitObjects = {
        base = ghc884Base;
        versions."8.8.4".opts = {
          splitSections = false;
          splitObjects = true;
        };
      };
      profiles.splitObjectsIntegerSimple = {
        base = ghc884Base;
        versions."8.8.4".opts = {
          splitSections = false;
          splitObjects = true;
          integerLibrary = "integer-simple";
        };
      };
      profiles.profiledCompiler = {
        base = family.versionTable."6.10.4".def.base;
        versions."6.10.4".opts.profile = "profiled-compiler";
        versions."6.12.3".opts.profile = "profiled-compiler";
        versions."7.4.2".opts.profile = "profiled-compiler";
        versions."7.8.4".opts.profile = "profiled-compiler";
        versions."8.0.2".opts.profile = "profiled-compiler";
        versions."8.8.4".opts.profile = "profiled-compiler";
        versions."9.0.2".opts = {
          dynamicCompiler = false;
          profiledCompiler = true;
        };
        versions."9.4.8".opts = {
          dynamicCompiler = false;
          profiledCompiler = true;
        };
        versions."9.12.4".opts = {
          dynamicCompiler = false;
          profiledCompiler = true;
        };
        versions."9.14.2".opts = {
          dynamicCompiler = false;
          profiledCompiler = true;
        };
      };
      profiles.integerSimple = {
        base = family.versionTable."6.12.3".def.base;
        versions."6.12.3".opts.integerLibrary = "integer-simple";
        versions."7.4.2".opts.integerLibrary = "integer-simple";
        versions."7.8.4".opts.integerLibrary = "integer-simple";
        versions."8.0.2".opts.integerLibrary = "integer-simple";
        versions."8.8.4".opts.integerLibrary = "integer-simple";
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
        versions."7.8.4".opts = {
          profile = "profiled-compiler";
          integerLibrary = "integer-simple";
        };
        versions."8.0.2".opts = {
          profile = "profiled-compiler";
          integerLibrary = "integer-simple";
        };
        versions."8.8.4".opts = {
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
        versions."7.8.4".opts = {
          profile = "dynamic-compiler";
          unregisterised = false;
          integerLibrary = "integer-gmp";
        };
        versions."8.0.2".opts = {
          profile = "dynamic-compiler";
          unregisterised = false;
          integerLibrary = "integer-gmp";
        };
        versions."8.8.4".opts = {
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
        versions."7.8.4".opts = {
          profile = "dynamic-compiler";
          unregisterised = false;
          integerLibrary = "integer-simple";
        };
        versions."8.0.2".opts = {
          profile = "dynamic-compiler";
          unregisterised = false;
          integerLibrary = "integer-simple";
        };
        versions."8.8.4".opts = {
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
        versions."7.8.4".opts = {
          profile = "dynamic-compiler";
          unregisterised = true;
          integerLibrary = "integer-gmp";
        };
        versions."8.0.2".opts = {
          profile = "dynamic-compiler";
          unregisterised = true;
          integerLibrary = "integer-gmp";
        };
        versions."8.8.4".opts = {
          profile = "dynamic-compiler";
          unregisterised = true;
          integerLibrary = "integer-gmp";
        };
        versions."9.0.2".opts = {
          unregisterised = true;
        };
        versions."9.4.8".opts.unregisterised = true;
        versions."9.12.4".opts.unregisterised = true;
        versions."9.14.2".opts.unregisterised = true;
      };
      profiles.unregisterisedIntegerSimple = {
        base = family.versionTable."7.4.2".def.base;
        versions."7.4.2".opts = {
          profile = "registered";
          unregisterised = true;
          integerLibrary = "integer-simple";
        };
        versions."7.8.4".opts = {
          profile = "dynamic-compiler";
          unregisterised = true;
          integerLibrary = "integer-simple";
        };
        versions."8.0.2".opts = {
          profile = "dynamic-compiler";
          unregisterised = true;
          integerLibrary = "integer-simple";
        };
        versions."8.8.4".opts = {
          profile = "dynamic-compiler";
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
        versions."7.8.4".opts = {
          profile = "profiled-compiler";
          unregisterised = true;
          integerLibrary = "integer-gmp";
        };
        versions."8.0.2".opts = {
          profile = "profiled-compiler";
          unregisterised = true;
          integerLibrary = "integer-gmp";
        };
        versions."8.8.4".opts = {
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
        versions."7.8.4".opts = {
          profile = "profiled-compiler";
          unregisterised = true;
          integerLibrary = "integer-simple";
        };
        versions."8.0.2".opts = {
          profile = "profiled-compiler";
          unregisterised = true;
          integerLibrary = "integer-simple";
        };
        versions."8.8.4".opts = {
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
        versions."7.8.4".opts = {
          profile = "dynamic-compiler";
          unregisterised = true;
          integerLibrary = "integer-gmp";
        };
        versions."8.0.2".opts = {
          profile = "dynamic-compiler";
          unregisterised = true;
          integerLibrary = "integer-gmp";
        };
        versions."8.8.4".opts = {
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
        versions."7.8.4".opts = {
          profile = "dynamic-compiler";
          unregisterised = true;
          integerLibrary = "integer-simple";
        };
        versions."8.0.2".opts = {
          profile = "dynamic-compiler";
          unregisterised = true;
          integerLibrary = "integer-simple";
        };
        versions."8.8.4".opts = {
          profile = "dynamic-compiler";
          unregisterised = true;
          integerLibrary = "integer-simple";
        };
      };
      profiles.staticCompiler = {
        base = family.versionTable."7.8.4".def.base;
        versions."7.8.4".opts = {
          profile = "registered";
          unregisterised = false;
          integerLibrary = "integer-gmp";
        };
        versions."8.0.2".opts = {
          profile = "registered";
          unregisterised = false;
          integerLibrary = "integer-gmp";
        };
        versions."8.8.4".opts = {
          profile = "registered";
          unregisterised = false;
          integerLibrary = "integer-gmp";
        };
        versions."9.0.2".opts = {
          dynamicCompiler = false;
        };
        versions."9.4.8".opts.dynamicCompiler = false;
        versions."9.12.4".opts.dynamicCompiler = false;
        versions."9.14.2".opts.dynamicCompiler = false;
      };
      profiles.staticCompilerIntegerSimple = {
        base = family.versionTable."7.8.4".def.base;
        versions."7.8.4".opts = {
          profile = "registered";
          unregisterised = false;
          integerLibrary = "integer-simple";
        };
        versions."8.0.2".opts = {
          profile = "registered";
          unregisterised = false;
          integerLibrary = "integer-simple";
        };
        versions."8.8.4".opts = {
          profile = "registered";
          unregisterised = false;
          integerLibrary = "integer-simple";
        };
      };
      profiles.unregisterisedStaticCompiler = {
        base = family.versionTable."7.8.4".def.base;
        versions."7.8.4".opts = {
          profile = "registered";
          unregisterised = true;
          integerLibrary = "integer-gmp";
        };
        versions."8.0.2".opts = {
          profile = "registered";
          unregisterised = true;
          integerLibrary = "integer-gmp";
        };
        versions."8.8.4".opts = {
          profile = "registered";
          unregisterised = true;
          integerLibrary = "integer-gmp";
        };
      };
      profiles.unregisterisedStaticCompilerIntegerSimple = {
        base = family.versionTable."7.8.4".def.base;
        versions."7.8.4".opts = {
          profile = "registered";
          unregisterised = true;
          integerLibrary = "integer-simple";
        };
        versions."8.0.2".opts = {
          profile = "registered";
          unregisterised = true;
          integerLibrary = "integer-simple";
        };
        versions."8.8.4".opts = {
          profile = "registered";
          unregisterised = true;
          integerLibrary = "integer-simple";
        };
      };
      profiles.profiledDynamicCompiler = {
        base = family.versionTable."7.8.4".def.base;
        versions."7.8.4".opts = {
          profile = "profiled-dynamic-compiler";
          # Upstream has p_dyn/thr_p_dyn, but no debug_p_dyn RTS way.
          debuggedCompiler = false;
          unregisterised = false;
          integerLibrary = "integer-gmp";
        };
        versions."8.0.2".opts = {
          profile = "profiled-dynamic-compiler";
          # Upstream has p_dyn/thr_p_dyn, but no debug_p_dyn RTS way.
          debuggedCompiler = false;
          unregisterised = false;
          integerLibrary = "integer-gmp";
        };
        versions."8.8.4".opts = {
          profile = "profiled-dynamic-compiler";
          # Upstream has p_dyn/thr_p_dyn, but no debug_p_dyn RTS way.
          debuggedCompiler = false;
          unregisterised = false;
          integerLibrary = "integer-gmp";
        };
      };
      profiles.profiledDynamicCompilerIntegerSimple = {
        base = family.versionTable."7.8.4".def.base;
        versions."7.8.4".opts = {
          profile = "profiled-dynamic-compiler";
          # Upstream has p_dyn/thr_p_dyn, but no debug_p_dyn RTS way.
          debuggedCompiler = false;
          unregisterised = false;
          integerLibrary = "integer-simple";
        };
        versions."8.0.2".opts = {
          profile = "profiled-dynamic-compiler";
          # Upstream has p_dyn/thr_p_dyn, but no debug_p_dyn RTS way.
          debuggedCompiler = false;
          unregisterised = false;
          integerLibrary = "integer-simple";
        };
        versions."8.8.4".opts = {
          profile = "profiled-dynamic-compiler";
          # Upstream has p_dyn/thr_p_dyn, but no debug_p_dyn RTS way.
          debuggedCompiler = false;
          unregisterised = false;
          integerLibrary = "integer-simple";
        };
      };
      profiles.unregisterisedProfiledDynamicCompiler = {
        base = family.versionTable."7.8.4".def.base;
        versions."7.8.4".opts = {
          profile = "profiled-dynamic-compiler";
          # Upstream has p_dyn/thr_p_dyn, but no debug_p_dyn RTS way.
          debuggedCompiler = false;
          unregisterised = true;
          integerLibrary = "integer-gmp";
        };
        versions."8.0.2".opts = {
          profile = "profiled-dynamic-compiler";
          # Upstream has p_dyn/thr_p_dyn, but no debug_p_dyn RTS way.
          debuggedCompiler = false;
          unregisterised = true;
          integerLibrary = "integer-gmp";
        };
        versions."8.8.4".opts = {
          profile = "profiled-dynamic-compiler";
          # Upstream has p_dyn/thr_p_dyn, but no debug_p_dyn RTS way.
          debuggedCompiler = false;
          unregisterised = true;
          integerLibrary = "integer-gmp";
        };
      };
      profiles.unregisterisedProfiledDynamicCompilerIntegerSimple = {
        base = family.versionTable."7.8.4".def.base;
        versions."7.8.4".opts = {
          profile = "profiled-dynamic-compiler";
          # Upstream has p_dyn/thr_p_dyn, but no debug_p_dyn RTS way.
          debuggedCompiler = false;
          unregisterised = true;
          integerLibrary = "integer-simple";
        };
        versions."8.0.2".opts = {
          profile = "profiled-dynamic-compiler";
          # Upstream has p_dyn/thr_p_dyn, but no debug_p_dyn RTS way.
          debuggedCompiler = false;
          unregisterised = true;
          integerLibrary = "integer-simple";
        };
        versions."8.8.4".opts = {
          profile = "profiled-dynamic-compiler";
          # Upstream has p_dyn/thr_p_dyn, but no debug_p_dyn RTS way.
          debuggedCompiler = false;
          unregisterised = true;
          integerLibrary = "integer-simple";
        };
      };
    }
  );
  # Profiles span older source eras too. Rebind these source eras through
  # the owned API so their GNU9 base cannot inherit an older profile's base.
  variants = builtins.mapAttrs (
    _: packages:
    packages
    // (
      if packages ? ghc_8_0_2 then
        { ghc_8_0_2 = packages.ghc_8_0_2.override { base = ghc802Base; }; }
      else
        { }
    )
    // (
      if packages ? ghc_8_8_4 then
        { ghc_8_8_4 = packages.ghc_8_8_4.override { base = ghc884Base; }; }
      else
        { }
    )
    // (
      if packages ? ghc_9_0_2 then
        { ghc_9_0_2 = packages.ghc_9_0_2.override { base = ghc902Base; }; }
      else
        { }
    )
    // (
      if packages ? ghc_9_4_8 then
        { ghc_9_4_8 = packages.ghc_9_4_8.override { base = ghc948Base; }; }
      else
        { }
    )
    // (
      if packages ? ghc_9_12_4 then
        { ghc_9_12_4 = packages.ghc_9_12_4.override { base = ghc912Base; }; }
      else
        { }
    )
    // (
      if packages ? ghc_9_14_2 then
        { ghc_9_14_2 = packages.ghc_9_14_2.override { base = ghc912Base; }; }
      else
        { }
    )
  ) familyVariants;
in
{
  recipes.${pname} = family;
  inherit canonical variants;
  inherit (family) instantiate;
  aliases = tvp.lib.packages.mkAliases { inherit pname versionTable canonical; };
}
