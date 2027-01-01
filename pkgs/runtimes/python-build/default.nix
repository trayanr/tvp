{ tvp, ... }:
tvp.lib.package {
  pname = "python-build";

  versions = [
    {
      builder = ./build.nix;
      deps = {
        xz = tvp.packages.xz_5;
        openssl = tvp.packages.openssl_3;
        zlib = tvp.packages.zlib_1;
        bzip2 = tvp.packages.bzip2_1;
      };
      patches = [
        {
          file = ./patches/subprocess-shell.patch;
          reason = "Store-layout adaptation: use the declared Bash instead of /bin/sh, which is absent in Nix build sandboxes.";
        }
      ]
      ++ [
        {
          file = ./patches/ssl-unexpected-eof.patch;
          reason = "OpenSSL can append a failed fatal-alert write after unexpected EOF; preserve CPython's strict/suppressed EOF handling instead of reporting the secondary system error.";
        }
      ];
      releases."3.12.5" = "sha256-+oouEsXmILCfU+ZbzYdVDS5aHi4Ev4upkdzFUROHY5c=";
    }
  ];

  source = tvp.lib.sources.archive {
    url = version: "https://www.python.org/ftp/python/${version}/Python-${version}.tar.xz";
    discovery = {
      type = "git-tags";
      url = "https://github.com/python/cpython";
      prefix = "v";
      include = version: builtins.match "[0-9]+(\\.[0-9]+)+" version != null;
    };
  };
  tests = import ./tests/installed.nix;
  testDeps.glibc = tvp.packages.glibc_2;
}
