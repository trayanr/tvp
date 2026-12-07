{ tvp, ... }:
let
  pname = "android-commandline-tools";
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
          unzip = tvp.packages.unzip;
          jdk = tvp.packages.jdk_21;
          androidCli = tvp.lib.packages.withConstraint {
            category = "artifact";
            reason = "Pinned Android CLI payload replaces the download launcher in this SDK archive.";
          } tvp.canonical.android-cli_1_1_16717390;
        };
        opts = {
          sourceLayout = {
            url = "https://dl.google.com/android/repository/commandlinetools-linux-15859902_latest.zip";
            packageMetadata = ./metadata-22.0.xml;
          };
          installedInterface = {
            sdkPath = "cmdline-tools/22.0";
            sdkmanagerCli = false;
          };
        };
        blob = {
          reason = "Pinned upstream Android SDK component distribution, with host tools adapted to the owned runtime.";
          needs = "A source Android toolchain and component build graph.";
          blocked.package = "android-sdk-from-source";
        };
      };
      releases."22.0" = "sha256-TkxGTxRadRK1fQiKxsJ4wDye6mEIhrNaXggE507t9YM=";
    }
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
          unzip = tvp.packages.unzip;
          jdk = tvp.packages.jdk_21;
          androidCli = tvp.lib.packages.withConstraint {
            category = "artifact";
            reason = "Matched pinned Android CLI payload for the released command-line tools.";
          } tvp.canonical.android-cli_1_1_16717390;
        };
        opts = {
          sourceLayout = {
            url = "https://dl.google.com/android/repository/commandlinetools-linux-16111833_latest.zip";
          };
        };
        blob = {
          reason = "Pinned upstream Android SDK component distribution, with host tools adapted to the owned runtime.";
          needs = "A source Android toolchain and component build graph.";
          blocked.package = "android-sdk-from-source";
        };
      };
      releases."23.0" = "sha256-CHeh0Ej+SiTv4u/1NspCI/et61hki7gZCdM8RGkYz6g=";
    }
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
          unzip = tvp.packages.unzip;
          jdk = tvp.packages.jdk_21;
          androidCli = tvp.lib.packages.withConstraint {
            category = "artifact";
            reason = "Pinned Android CLI satisfies the released SDK manager frontend's minimum 1.0.16500706 without an unpinned launcher download.";
          } tvp.canonical.android-cli_1_1_16919734;
        };
        opts = {
          sourceLayout = {
            url = "https://dl.google.com/android/repository/commandlinetools-linux-17093898_latest.zip";
            packageMetadata = ./metadata-24.0.xml;
          };
          installedInterface = {
            sdkPath = "cmdline-tools/24.0";
            sdkmanagerNoDowngrade = true;
          };
        };
        blob = {
          reason = "Pinned upstream Android SDK component distribution, with host tools adapted to the owned runtime.";
          needs = "A source Android toolchain and component build graph.";
          blocked.package = "android-sdk-from-source";
        };
      };
      releases."24.0" = "sha256-xxpa0Cj4zQ7XRLCHa+sAB/k9CCp7o+IVaFuytkINqdM=";
    }
  ];
  family = tvp.lib.packages.mkFamily {
    inherit pname versionTable;
    source = tvp.lib.sources.archive {
      url = version: versionTable.${version}.def.opts.sourceLayout.url;
      discovery = {
        type = "android-repository";
        scope = "Published SDK repository index; superseded revisions may be absent.";
        url = "https://dl.google.com/android/repository/repository2-3.xml";
        packagePrefix = "cmdline-tools;";
      };
    };
    tests = import ./tests/installed.nix;
    testDeps = { };
  };
  canonical = tvp.lib.packages.mkVersions family;
in
{
  recipes."android-commandline-tools" = family;
  inherit canonical;
  inherit (family) instantiate;
  aliases = tvp.lib.packages.mkAliases { inherit pname versionTable canonical; };
}
