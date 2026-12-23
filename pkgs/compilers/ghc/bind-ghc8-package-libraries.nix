{
  lib,
  grep,
  sed,
}:
{
  sourceLayout,
  packageRuntimeLibraries,
  linkerFlagsFor,
}:
let
  runtimeSteps = import ./installed-runtime-steps.nix { inherit lib; };
in
lib.removeSuffix "\n" ''
  db="$out/${sourceLayout.packageDatabase}"
  pkg="$out/${sourceLayout.packageManager}"
  "$pkg" --global --global-package-db="$db" recache
  ${runtimeSteps.bindPackageLibraries {
    inherit
      grep
      sed
      packageRuntimeLibraries
      linkerFlagsFor
      ;
    databaseFlag = "--global-package-db";
    prepareLdOptions = name: ''
      # GHC8 omits an empty ld-options field when rendering a package.
      # Restore that empty field before prepending declared providers;
      # read errors and duplicate fields must still fail validation.
      ldOptions=$(${grep}/bin/grep -c '^ld-options:' ${name}.original) || {
        ldOptionsStatus=$?
        test "$ldOptionsStatus" = 1
        test "$ldOptions" = 0
      }
      if test "$ldOptions" = 0; then
        printf '\nld-options:\n' >> ${name}.original
      fi
    '';
  }}
  "$pkg" --global --global-package-db="$db" check
''
