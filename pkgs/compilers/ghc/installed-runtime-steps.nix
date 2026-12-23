{ lib }:
let
  trim = lib.removeSuffix "\n";
in
{
  haskellLibraryPaths =
    topDirectory:
    trim ''
      # GHC's dynamic package SONAMEs live in versioned package directories.
      # Bind the complete installed provider set for dynamic hosts and GHCi.
      selfPaths="$out/${topDirectory}"
      find "$out/${topDirectory}" -type f -name 'libHS*.so' -printf '%h\n' | sort -u > haskell-library-directories.txt
      test -s haskell-library-directories.txt
      while IFS= read -r directory; do
        test "$directory" = "$out/${topDirectory}" || selfPaths="$selfPaths:$directory"
      done < haskell-library-directories.txt
    '';

  prependLibraryRpaths =
    {
      patchelf,
      elfDirectory ? "$out/lib",
    }:
    trim ''
      find "${elfDirectory}" -type f -print0 | while IFS= read -r -d "" file; do
        case "$(head -c 4 "$file")" in
          $'\177ELF')
            if rpath=$(${patchelf}/bin/patchelf --print-rpath "$file" 2>/dev/null); then
              ${patchelf}/bin/patchelf --set-rpath "$selfPaths''${rpath:+:$rpath}" "$file"
            fi
            ;;
        esac
      done
    '';

  bindPackageLibraries =
    {
      grep,
      sed,
      databaseFlag,
      packageRuntimeLibraries,
      prepareLdOptions ? (_: ""),
      linkerFlagsFor ? (p: ''"-Wl,-rpath,${p}/lib" ''),
    }:
    lib.concatStringsSep "\n" (
      lib.mapAttrsToList (name: libraries: ''
        "$pkg" --global ${databaseFlag}="$db" describe ${name} > ${name}.original
        ${prepareLdOptions name}test "$(${grep}/bin/grep -c '^ld-options:' ${name}.original)" = 1
        test "$(${grep}/bin/grep -c '^library-dirs:' ${name}.original)" = 1
        ${sed}/bin/sed -e 's|^library-dirs:[[:space:]]*|library-dirs: ${
          lib.concatMapStrings (p: ''"${p}/lib" '') libraries
        }|' -e 's|^ld-options:[[:space:]]*|ld-options: ${lib.concatMapStrings linkerFlagsFor libraries}|' \
          ${name}.original > ${name}.bound
        "$pkg" --global ${databaseFlag}="$db" update ${name}.bound
      '') packageRuntimeLibraries
    );

  preparePackageDatabaseForRelocation =
    {
      packageDatabase,
      requireNonemptyCache ? false,
      retainEmptyLock ? false,
    }:
    trim ''
      # Binary cache is rebuilt from the relocated text registrations.
      ${lib.optionalString requireNonemptyCache ''
        test -s "$out/${packageDatabase}/package.cache"
      ''}rm "$out/${packageDatabase}/package.cache"
      ${lib.optionalString retainEmptyLock ''
        # GHC8.8 keeps an empty lock file for read-only database access.
        # Preserve that installed interface while rejecting other non-text state.
        test -f "$out/${packageDatabase}/package.cache.lock"
        test ! -s "$out/${packageDatabase}/package.cache.lock"
      ''}test -z "$(find "$out/${packageDatabase}" -type f ! -name '*.conf'${lib.optionalString retainEmptyLock " ! -name package.cache.lock"} -print)"
    '';

  rejectArtifactPrefix =
    {
      grep,
      indent ? "",
    }:
    lib.replaceStrings [ "\n" ] [ "\n${indent}" ] (trim ''
      if ${grep}/bin/grep -a -r -l -F "$TVP_ARTIFACT_ROOT" "$out"; then
        printf '%s\n' 'GHC output retains an internal artifact prefix.' >&2
        exit 1
      fi
    '');
}
