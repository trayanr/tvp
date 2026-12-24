{ lib, tools }:
let
  inherit (import ./installed-runtime-steps.nix { inherit lib; }) prependLibraryRpaths;
in
{
  bindPaths =
    {
      runtimePath,
      topDirectory,
      packageDatabase,
      elfDirectory,
    }:
    ''
      ${(import ./bind-launcher-path.nix { inherit lib; }).bashOnly {
        inherit (tools) bash;
        inherit runtimePath;
      }}

      top="$out/${topDirectory}"
      find "$top" -type f -name 'libHS*.so' -printf '%h\n' | sort -u > library-dirs
      test -s library-dirs
      selfPaths=$(paste -sd: library-dirs)
      ${prependLibraryRpaths {
        inherit (tools) patchelf;
        inherit elfDirectory;
      }}

      # The package registrations supply -l flags to native consumers.
      # Library directories resolve those flags at link time. Record the
      # corresponding search paths for the resulting ELF executables.
      db="$out/${packageDatabase}"
      addRuntimeSearchPath() {
        local registration=$1 directory=$2
        if ! grep -q '^ld-options:' "$registration"; then
          printf '\nld-options:\n' >> "$registration"
        fi
        test "$(grep -c '^ld-options:' "$registration")" = 1
        ${tools.sed}/bin/sed -i \
          "s|^ld-options:[[:space:]]*|ld-options: \"-Wl,-rpath,$directory\" |" "$registration"
      }

    '';

  makeRegistrations =
    {
      numactl,
      ffi,
      ncurses,
      gmp,
      bignumRegistration,
    }:
    ''
      # Upstream lists -lnuma but omits its link-time directory.
      rtsConf="$db/rts.conf"
      test "$(grep -c '^library-dirs:' "$rtsConf")" = 1
      ${tools.sed}/bin/sed -i \
        -e 's|^library-dirs:[[:space:]]*|library-dirs: "${numactl}/lib" |' "$rtsConf"
      addRuntimeSearchPath "$rtsConf" '${numactl}/lib'
      addRuntimeSearchPath "$rtsConf" '${ffi}/lib'
      addRuntimeSearchPath "$db/terminfo-0.4.1.5.conf" '${ncurses}/lib'
      ${lib.optionalString (bignumRegistration != null) ''
        addRuntimeSearchPath "$db/${bignumRegistration}" '${gmp}/lib'
      ''}
    '';
}
