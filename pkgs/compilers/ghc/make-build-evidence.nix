{
  lib,
  grep ? null,
}:
let
  trim = lib.removeSuffix "\n";
in
rec {
  checkedMake =
    {
      staged ? false,
    }:
    let
      failure =
        if staged then
          trim ''
            then
                printf '%s\n' 'An original recursive Make step failed.' >&2
                exit 1
              fi
          ''
        else
          "then exit 1; fi";
    in
    trim ''
      checked() {
        name=$1; shift
        set +e
        "$@" 2>&1 | tee "build-logs/$name.log"
        status=("''${PIPESTATUS[@]}")
        set -e
        test "''${status[0]}" = 0
        test "''${status[1]}" = 0
        if ${grep}/bin/grep -nE '\*\*\* (\[|No rule)' "build-logs/$name.log"; ${failure}
      }
    '';

  verifyGeneratedGmp = gmp: ''
    ${grep}/bin/grep -E '^[[:space:]]*HaveLibGmp[[:space:]]*=[[:space:]]*YES$' libraries/integer-gmp/gmp/config.mk
    ${grep}/bin/grep -F -x 'GMP_INCLUDE_DIRS = ${gmp}/include' libraries/integer-gmp/gmp/config.mk
    ${grep}/bin/grep -F -x 'GMP_LIB_DIRS = ${gmp}/lib' libraries/integer-gmp/gmp/config.mk
    sha256sum libraries/integer-gmp/gmp/config.mk >> configured-inputs.sha256
  '';

  prepareGeneratedComparison =
    {
      directory,
      extraManifests ? [ ],
    }:
    trim ''
      install -d "$out/share/doc/ghc" "$out/share/licenses/ghc" \
        "$out/${directory}/shipped" \
        "$out/${directory}/regenerated"
      cp source-inputs.sha256 reference-inputs.sha256 configured-inputs.sha256 \
        grammar-inputs.txt lexer-inputs.txt hsc-inputs.txt${
          lib.concatMapStrings (file: " ${file}") extraManifests
        } "$out/share/doc/ghc/"
      : > generated-inputs.sha256
    '';

  # Older releases compare the stage products with each other. GHC8 also
  # requires every stage product to match the shipped counterpart.
  collectGeneratedSources =
    {
      directory,
      sources,
      components,
      compareWithShipped ? false,
    }:
    let
      reference = if compareWithShipped then ''"shipped/$generated"'' else ''"$actual"'';
    in
    trim ''
      ${prepareGeneratedComparison { inherit directory; }}
      normalize_generated() {
        ${grep}/bin/grep -v -E -e '^[[:space:]]*$' \
          -e '^\{-# LINE [0-9]+ "[^"]*" #-\}$' \
          -e '^# [0-9]+ "[^"]*"( [0-9]+)*$' "$1"
      }
      for generated in ${lib.concatStringsSep " " sources}; do
        case "$generated" in
          ${lib.concatMapStringsSep "\n    " (
            component: "${component}/*) component=${component} ;;"
          ) components}
          *) exit 1 ;;
        esac
        basename=''${generated##*/}
        find "$component" -type f -path "*/build/*" -name "$basename" | sort > generated-candidates.txt
        if test ! -s generated-candidates.txt; then
          find "$component" -type f -name "$basename" | sort > generated-candidates.txt
        fi
        test -s generated-candidates.txt
        actual=$(head -n1 generated-candidates.txt)
        normalize_generated ${reference} > generated-reference.normalized${
          lib.optionalString compareWithShipped (
            "\n  normalize_generated \"$actual\" > generated-candidate.normalized"
            + "\n  cmp generated-reference.normalized generated-candidate.normalized"
          )
        }
        while IFS= read -r candidate; do
          normalize_generated "$candidate" > generated-candidate.normalized
          cmp generated-reference.normalized generated-candidate.normalized
        done < generated-candidates.txt
        sha256sum "$actual" >> generated-inputs.sha256
        install -Dm644 "shipped/$generated" "$out/${directory}/shipped/$generated"
        install -Dm644 "$actual" "$out/${directory}/regenerated/$generated"
      done
      cp generated-inputs.sha256 "$out/share/doc/ghc/"
    '';

  installBuildDocumentation =
    {
      referenceRecipe,
      referenceName,
      authoredManuals ? true,
      readme ? null,
    }:
    trim ''
      cp -r build-logs "$out/share/doc/ghc/"
      cp mk/config.mk mk/build.mk "$out/share/doc/ghc/"
      cp ${lib.escapeShellArg referenceRecipe} "$out/share/doc/ghc/${referenceName}"
      ${lib.optionalString authoredManuals ''
        cp -r docs "$out/share/doc/ghc/authored-manuals"
      ''}cp LICENSE "$out/share/licenses/ghc/GHC-LICENSE"
      ${
        lib.optionalString (readme != null) ''
          cp ${readme} "$out/share/doc/ghc/TVP.md"
        ''
      }cp bootstrap-reference/LICENSE "$out/share/licenses/ghc/Andrea-Bedini-BSD-3-Clause"
      ${installLibraryLicenses { }}
    '';

  installLibraryLicenses =
    {
      indent ? "",
    }:
    lib.replaceStrings [ "\n" ] [ "\n${indent}" ] (trim ''
      find libraries -name LICENSE -type f | while IFS= read -r file; do
        install -Dm644 "$file" "$out/share/licenses/ghc/$file"
      done
    '');
}
