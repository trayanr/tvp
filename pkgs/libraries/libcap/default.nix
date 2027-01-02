{ tvp, ... }:
tvp.lib.package {
  pname = "libcap";

  versions = [
    {
      builder = ./build.nix;
      deps = {
        gperf = tvp.packages.gperf_3;
        go = tvp.packages.go_1;
        libpam = tvp.packages.libpam;
      };
      patches = [
        {
          file = ./patches/captree-psx-prerequisite.patch;
          reason = "Populate the vendored psx module before the offline captree build.";
        }
      ];
      releases."2.78" = "sha256-DWIeVi/ZMsz2e5Zg+wGORopoPXuCdUHfJ4EyKMmWuxE=";
    }
  ];
  profiles.static-tools.versions."2.78".opts.dynamicTools = false;

  source = tvp.lib.sources.directory {
    url = "https://www.kernel.org/pub/linux/libs/security/linux-privs/libcap2/";
    archive = "libcap-{version}.tar.xz";
    discovery = {
      pattern = "libcap-[0-9]+\\.[0-9]+\\.tar\\.xz";
      normalise = tvp.lib.versions.fromArchiveName {
        prefix = "libcap-";
        suffixes = [ ".tar.xz" ];
      };
    };
  };

  testDeps = {
    go = tvp.packages.go_1;
    pkg-config = tvp.packages.pkg-config;
  };
  tests = import ./tests;
}
