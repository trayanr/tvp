{ pkgs, tvp }:
let
  pname = "genapply";
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build-6.2.2.nix;
        opts.unregistered = false;
        patches = [
          {
            file = ./patches/0001-modern-pretty-imports.patch;
            reason = "Use actual modern base/Pretty imports and its document-composition operator, preserving the complete generator and original target-header semantics without fabricating a GHC version or replacing Pretty.";
          }
        ];
        deps = {
          microhs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Build the complete authored GHC RTS generator with source-built MicroHs0.17 before native GHC is available.";
          } tvp.packages.microhs-bootstrap_0_17_0_0;
          cpphs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Use declared source-built cpphs1.20.9 to expand actual selected target configuration and the original MachRegs header at its original source path.";
          } tvp.packages.cpphs_1_20_9;
          pretty = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Use the complete actual Pretty1.1.3.6 source modules and shared MicroHs base class identities; do not replace the authored generator's document library with a shim.";
          } tvp.packages.pretty-bootstrap_1_1_3_6;
        };
      };
      # The utility's catalogue version is the verified GHC source-bundle version.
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
  variants = tvp.lib.packages.mkVariants (
    family
    // {
      inherit pkgs;
      profiles.unregistered = {
        base = family.versionTable."6.2.2".def.base;
        versions."6.2.2".opts.unregistered = true;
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
