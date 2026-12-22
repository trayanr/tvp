# Keep the release's build checks and retained evidence beside its recipe.
{
  lib,
  grep,
  gmp,
  sourceLayout,
  buildFeatures,
  integerLibrary,
  version,
}:
{
  verifyGmpConfiguration = ''
    # Match the generated Cabal config that integer-gmp/ghc.mk includes.
    gmpConfig=libraries/integer-gmp/dist-install/build/config.mk
    ${grep}/bin/grep -E '^[[:space:]]*HaveLibGmp[[:space:]]*=[[:space:]]*YES$' "$gmpConfig"
    ${grep}/bin/grep -F -x 'GMP_INCLUDE_DIRS = ${gmp}/include' "$gmpConfig"
    ${grep}/bin/grep -F -x 'GMP_LIB_DIRS = ${gmp}/lib' "$gmpConfig"
    sha256sum "$gmpConfig" >> configured-inputs.sha256
  '';

  verifyInstalledCompiler = lib.removeSuffix "\n" ''
    test -x "$out/${sourceLayout.nativeExecutable}"
    test -x "$out/${sourceLayout.nativePackageManager}"
    test -s "$out/${sourceLayout.packageDatabase}/package.cache"
    test -s "$out/${sourceLayout.hsc2hsTemplate}"
    test -s "$out/${sourceLayout.haddockDataDirectory}/html/Ocean.theme/ocean.css"
    test -x "$out/${sourceLayout.externalInterpreter}"
    test -x "$out/${sourceLayout.externalInterpreterProfiling}"
    test -x "$out/${sourceLayout.externalInterpreterDynamic}"
    test -x "$out/${sourceLayout.externalInterpreterProfilingDynamic}"
    for way in ${lib.concatStringsSep " " buildFeatures.runtimeWays}; do
      case "$way" in
        v) suffix=.a ;;
        *dyn) prefix=''${way%_dyn}; test "$way" != dyn || prefix=; suffix="''${prefix:+_$prefix}-ghc${version}.so" ;;
        *) suffix="_$way.a" ;;
      esac
      test -s "$out/${sourceLayout.rtsDirectory}/libHSrts$suffix" || {
        printf 'ghc: missing installed RTS way %s at %s\n' "$way" "$out/${sourceLayout.rtsDirectory}/libHSrts$suffix" >&2
        exit 1
      }
    done
    # Cabal's original install does not know the new combined p_dyn way.
    # Its source-owned extension must install both module interfaces and DSOs.
    for name in base ${integerLibrary} ghc; do
      "$out/bin/ghc-pkg" field "$name" import-dirs --simple-output > import-directories.txt
      found=0
      for directory in $(cat import-directories.txt); do
        if test -d "$directory" && test -n "$(find "$directory" -name '*.p_dyn_hi' -print -quit)"; then
          found=1
        fi
      done
      test "$found" = 1
      for library in $("$out/bin/ghc-pkg" field "$name" hs-libraries --simple-output); do
        test -n "$(find "$out/${sourceLayout.topDirectory}" -name "lib''${library}_p-ghc8.8.4.so" -print -quit)"
      done
    done
    test -x "$out/bin/ghctags"
    for name in ${lib.concatStringsSep " " buildFeatures.enabledPackages}; do
      "$out/bin/ghc-pkg" --simple-output list "$name" | ${grep}/bin/grep -E "(^| )$name-[0-9]" >&2 || {
        printf 'ghc: missing installed package %s\n' "$name" >&2
        exit 1
      }
    done
  '';

  installBuildEvidence = lib.removeSuffix "\n" ''
    install -d "$out/share/doc/ghc" "$out/share/licenses/ghc" \
      "$out/${sourceLayout.sourceComparisonDirectory}/shipped" \
      "$out/${sourceLayout.sourceComparisonDirectory}/regenerated"
    cp source-inputs.sha256 reference-inputs.sha256 configured-inputs.sha256 \
      grammar-inputs.txt lexer-inputs.txt hsc-inputs.txt "$out/share/doc/ghc/"
    : > generated-inputs.sha256
    normalize_generated() {
      ${grep}/bin/grep -v -E -e '^[[:space:]]*$' \
        -e '^\{-# LINE [0-9]+ "[^"]*" #-\}$' \
        -e '^# [0-9]+ "[^"]*"( [0-9]+)*$' "$1"
    }
    for generated in ${lib.concatStringsSep " " buildFeatures.generatedSources}; do
      case "$generated" in
        compiler/*) component=compiler ;;
        utils/hpc/*) component=utils/hpc ;;
        utils/genprimopcode/*) component=utils/genprimopcode ;;
        utils/haddock/*) component=utils/haddock ;;
        libraries/Cabal/*) component=libraries/Cabal ;;
        *) exit 1 ;;
      esac
      basename=''${generated##*/}
      find "$component" -type f -path "*/build/*" -name "$basename" | sort > generated-candidates.txt
      if test ! -s generated-candidates.txt; then
        find "$component" -type f -name "$basename" | sort > generated-candidates.txt
      fi
      test -s generated-candidates.txt
      actual=$(head -n1 generated-candidates.txt)
      normalize_generated "shipped/$generated" > generated-reference.normalized
      normalize_generated "$actual" > generated-candidate.normalized
      cmp generated-reference.normalized generated-candidate.normalized
      while IFS= read -r candidate; do
        normalize_generated "$candidate" > generated-candidate.normalized
        cmp generated-reference.normalized generated-candidate.normalized
      done < generated-candidates.txt
      sha256sum "$actual" >> generated-inputs.sha256
      install -Dm644 "shipped/$generated" "$out/${sourceLayout.sourceComparisonDirectory}/shipped/$generated"
      install -Dm644 "$actual" "$out/${sourceLayout.sourceComparisonDirectory}/regenerated/$generated"
    done
    cp generated-inputs.sha256 "$out/share/doc/ghc/"
    printf '%s\n' 'Native Happy1.19.12 installed templates used unchanged; Alex3.2.5 grammars reconstructed from verified authored sources.' > "$out/share/doc/ghc/generator-provenance.txt"
    cp -r build-logs "$out/share/doc/ghc/"
    cp mk/config.mk mk/build.mk "$out/share/doc/ghc/"
    cp bootstrap-reference/ghc88/default.nix "$out/share/doc/ghc/REFERENCE-ghc88.nix"
    cp -r docs "$out/share/doc/ghc/authored-manuals"
    cp LICENSE "$out/share/licenses/ghc/GHC-LICENSE"
    cp ${./README-8.8.4.md} "$out/share/doc/ghc/TVP.md"
    cp bootstrap-reference/LICENSE "$out/share/licenses/ghc/Andrea-Bedini-BSD-3-Clause"
    find libraries -name LICENSE -type f | while IFS= read -r file; do
      install -Dm644 "$file" "$out/share/licenses/ghc/$file"
    done
  '';
}
