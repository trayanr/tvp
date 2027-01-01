{ tvp, ... }:
let
  versionTable = android-ndk.recipes.android-ndk.versionTable;
  android-ndk = tvp.lib.package {
    pname = "android-ndk";

    versions = [
      {
        builder = ./build-r28.nix;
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
          zlib = tvp.packages.zlib_1;
          gnumake = tvp.packages.gnumake;
        };
        opts = {
          sourceLayout = {
            url = "https://dl.google.com/android/repository/android-ndk-r28c-linux.zip";
          };
        };
        blob = {
          reason = "Pinned upstream Android SDK component distribution, with host tools adapted to the owned runtime.";
          needs = "A source Android toolchain and component build graph.";
          blocked.package = "android-sdk-from-source";
        };
        releases."28.2.13676358" = "sha256-37INOW3yjKAqjHCDFLgUpNlh3JB0+aFhkydG+BWqVS8=";
      }
      {
        builder = ./build-r28.nix;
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
          zlib = tvp.packages.zlib_1;
          gnumake = tvp.packages.gnumake;
        };
        opts = {
          sourceLayout = {
            url = "https://dl.google.com/android/repository/android-ndk-r29-linux.zip";
            archiveRoot = "android-ndk-r29";
            packageMetadata = ./metadata-29.0.14206865.xml;
          };
          installedInterface.sdkPath = "ndk/29.0.14206865";
        };
        blob = {
          reason = "Pinned upstream Android SDK component distribution, with host tools adapted to the owned runtime.";
          needs = "A source Android toolchain and component build graph.";
          blocked.package = "android-sdk-from-source";
        };
        releases."29.0.14206865" = "sha256-Sru83IQvPUh5IG6WldUnCWA+Ut1o08H/8Es7Xnowjs8=";
      }
      {
        builder = ./build-r30.nix;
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
          zlib = tvp.packages.zlib_1;
          gnumake = tvp.packages.gnumake;
        };
        opts = {
          sourceLayout = {
            url = "https://dl.google.com/android/repository/android-ndk-r30-linux.zip";
          };
        };
        blob = {
          reason = "Pinned upstream Android SDK component distribution, with host tools adapted to the owned runtime.";
          needs = "A source Android toolchain and component build graph.";
          blocked.package = "android-sdk-from-source";
        };
        releases."30.0.16248370" = "sha256-dTYR9BDQAs/NPz3C70mq1TIInTGAtDbAYKkL8Py2TfI=";
      }
    ];

    source = tvp.lib.sources.archive {
      url = version: versionTable.${version}.def.opts.sourceLayout.url;
      discovery = {
        type = "android-repository";
        scope = "Published SDK repository index; superseded revisions may be absent.";
        url = "https://dl.google.com/android/repository/repository2-3.xml";
        packagePrefix = "ndk;";
      };
    };
    tests = import ./tests/installed.nix;
    testDeps = { };
  };
in
android-ndk
