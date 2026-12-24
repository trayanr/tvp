{ tvp, ... }:
let
  pname = "android-cli";
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build.nix;
        deps = {
          runtimeLibc = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Exact earlier source-GNU host libc selected by the released SDK adapter; preserve this generation independently of public compiler aliases.";
          } tvp.bases.gcc_16.full.compiler.libc;
          runtimeCompiler = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Exact earlier source-GNU host compiler runtime selected by the released SDK adapter; preserve its overridable runtime-payload role.";
          } tvp.bases.gcc_16.full.compiler.cc;

        };
        blob = {
          reason = "Pinned Android CLI executable; replaces the command-line tools launcher which otherwise downloads an unpinned latest binary.";
          needs = "A source build of Android CLI and its dependency graph.";
          blocked.package = "android-cli-from-source";
        };
      };
      releases = {
        "1.1.16717390" = "sha256-s07Quu7/oqruJyDYJJG5dYNWluLlaEBEkHi+yIVDZWQ=";
        "1.1.16919734" = "sha256-mAN4Td8k1GmZKe7OUZ/6iwZq+pork71YdJs8bSyq7uw=";
        "1.1.17123800" = "sha256-E1Dk8YIBW4M/Xp6AynzejRT59geNEQ1E+++HshVWyT8=";
      };
    }
  ];
  family = tvp.lib.packages.mkFamily {
    inherit pname versionTable;
    source = tvp.lib.sources.archive {
      url = version: "https://dl.google.com/android/cli/${version}/linux_x86_64/android-cli";
      discovery = {
        type = "directory-index";
        url = "https://developer.android.com/tools/agents/android-cli/release-notes";
        # Release-note headings retain the complete published version, including
        # the build number used by the immutable download URL.
        pattern = ''data-text="Version [0-9]+(\.[0-9]+)+ \([^"]+\)"'';
        normalise =
          heading:
          let
            match = builtins.match ''data-text="Version ([0-9]+(\.[0-9]+)+) \([^"]+\)"'' heading;
          in
          if match == null then null else builtins.head match;
      };
    };
    tests = import ./tests/installed.nix;
    testDeps.zip = tvp.packages.zip;
  };
  canonical = tvp.lib.packages.mkVersions family;
in
{
  recipes."android-cli" = family;
  inherit canonical;
  inherit (family) instantiate;
  aliases = tvp.lib.packages.mkAliases { inherit pname versionTable canonical; };
}
