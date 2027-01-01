{ tvp, ... }:
tvp.lib.package {
  pname = "pcre2";

  versions = [
    {
      builder = ./build.nix;
      deps = {
        bzip2 = tvp.packages.bzip2_1;
        pkgConfig = tvp.packages.pkg-config;
        readline = tvp.packages.readline_8;
        zlib = tvp.packages.zlib_1;
      };
      releases = {
        "10.44" = "sha256-008C4RPPcZOh6/J3DTrFJwiNSF1OBH7RDl0hfG713pY=";
        "10.47" = "sha256-R/6MmUYSUNQviebo/a66naBXhV0G63/AjZygP9CNe8c=";
        "10.48" = "sha256-tsaP3286wxOItQqon/D8ScAMmHwW57UUZJHRIAPyyO0=";
        "10.49" = "sha256-U8FW4bpBaiDajmU5XaoTLaDYDnaRBCTKyj/Nrngx04Q=";
      };
    }
  ];

  source = tvp.lib.sources.archive {
    url =
      version:
      "https://github.com/PCRE2Project/pcre2/releases/download/pcre2-${version}/pcre2-${version}.tar.bz2";
    discovery = import ./upstream.nix;
  };
  tests = import ./tests/installed.nix;
  testDeps = {
    gzip = tvp.packages.gzip;
    perl = tvp.packages.perl_5;
  };
}
