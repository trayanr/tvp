{ pkgs, tvp }:
let
  pname = "cmake";
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build-4.4.5-current.nix;
        deps = {

          openssl = tvp.packages.openssl;
          zlib = tvp.packages.zlib_1;
          bzip2 = tvp.packages.bzip2_1;
          xz = tvp.packages.xz_5;
          zstd = tvp.packages.zstd_1;
        };
        patches = [
          {
            file = ./patches/store-shell.patch;
            reason = "Bind generated Makefile and execute_process shell commands to the selected Bash in store-only sandboxes.";
          }
        ];
        opts = {
          docDirectory = "share/doc/cmake-4.4";
          bundledLicenseFiles = [
            "Utilities/cmliblzma/COPYING"
            "Utilities/cmzlib/Copyright.txt"
            "Utilities/cmzstd/LICENSE"
          ];
        };
      };
      releases = {
        "4.4.5" = "sha256-oMVMiKu4B43Y7MrbcX/GuxlL8Y59RMhjCZECiIhuBOI=";
      };
    }
    {
      def = {
        builder = ./build-4.4.5-current.nix;
        deps = {
          openssl = tvp.packages.openssl;
          zlib = tvp.packages.zlib_1;
          bzip2 = tvp.packages.bzip2_1;
          xz = tvp.packages.xz_5;
          zstd = tvp.packages.zstd_1;
          curl = tvp.packages.curl;
          ncurses = tvp.packages.ncurses_6;
        };
        patches = [
          {
            file = ./patches/store-shell.patch;
            reason = "Bind generated Makefile and execute_process shell commands to the selected Bash in store-only sandboxes.";
          }
        ];
        opts = {
          docDirectory = "share/doc/cmake-4.5";
          bundledLicenseFiles = [
            "Utilities/cmliblzma/COPYING"
            "Utilities/cmzlib/Copyright.txt"
            "Utilities/cmzstd/LICENSE"
          ];
        };
      };
      releases = {
        "4.5.2" = "sha256-ZD0w0ek56vgnqajE8ew/9nwvbfn4uQ3FI/LDfrVFoqc=";
      };
    }
  ];
  testDeps = {
    ninja = tvp.packages.ninja;
    jsonC = tvp.packages.json-c;
    pkgConfig = tvp.packages.pkg-config;
    mpfr = tvp.packages.mpfr;
    sentinel = tvp.lib.tests.fixtures.sentinel;
    alternateSource = tvp.lib.tests.fixtures.alternateSource;
    androidBuildTools = tvp.packages.android-build-tools_36;
    androidPlatform = tvp.lib.packages.withConstraint {
      category = "artifact";
      reason = "Use the API 36 platform paired with Android Build Tools 36 for the APK fixture.";
    } tvp.canonical."android-platform_36_r2";
    jdk = tvp.packages.jdk_21;
  };
  family = tvp.lib.packages.mkFamily {
    inherit pname versionTable testDeps;

    source = tvp.lib.sources.archive {
      url =
        version: "https://github.com/Kitware/CMake/releases/download/v${version}/cmake-${version}.tar.gz";
      discovery = {
        type = "git-tags";
        url = "https://github.com/Kitware/CMake.git";
        normalise = tag: pkgs.lib.removePrefix "v" tag;
        include = version: builtins.match "[0-9]+(\\.[0-9]+)*" version != null;
      };
    };
    tests = import ./tests;
  };
  canonical = tvp.lib.packages.mkVersions family;
in
{
  recipes."cmake" = family;
  inherit canonical;
  inherit (family) instantiate;
  aliases = tvp.lib.packages.mkAliases { inherit pname versionTable canonical; };
}
