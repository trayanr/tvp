{ tvp, ... }:
let
  testDeps = {
    python = tvp.packages.python_3;
    jdk = tvp.packages.jdk_21;
    autoconf = tvp.packages.autoconf;
    automake = tvp.packages.automake;
    libtool = tvp.packages.libtool;
  };
in
tvp.lib.package {
  pname = "gettext";
  inherit testDeps;

  versions = [
    {
      builder = ./build-1.0-current.nix;
      deps = {

        json-c = tvp.packages.json-c_0;
        curl = tvp.packages.curl;
        ncurses = tvp.packages.ncurses;
        libxml2 = tvp.packages.libxml2_2;
        zlib = tvp.packages.zlib_1;
        acl = tvp.packages.acl;
        attr = tvp.packages.attr;
        perl = tvp.packages.perl_5;
        python = tvp.packages.python_3;
        jdk = tvp.packages.jdk_21;
      };
      releases = {
        "1.0" = "sha256-cRMqP7ceaCRbjyrE6elxN9PlwC9BVjbrUIrmB7wBrdc=";
      };
    }
  ];

  source = tvp.lib.sources.archive {
    url = version: "https://mirrors.kernel.org/gnu/gettext/gettext-${version}.tar.xz";
    fetch =
      { version, sha256 }:
      tvp.lib.sources.fetchMirrors {
        certificates = tvp.packages.ca-certificates;
        urls = [
          "https://mirrors.kernel.org/gnu/gettext/gettext-${version}.tar.xz"
          "https://ftp.gnu.org/gnu/gettext/gettext-${version}.tar.xz"
        ];
        inherit sha256;
      };
    discovery = {
      type = "directory-index";
      url = "https://ftp.gnu.org/gnu/gettext/";
      pattern = "gettext-[0-9]+(\\.[0-9]+)*\\.tar\\.(gz|xz|lz)";
      normalise =
        file:
        let
          m = builtins.match "gettext-([0-9]+(\\.[0-9]+)*)\\.tar\\.(gz|xz|lz)" file;
        in
        if m == null then null else builtins.head m;
    };
  };
  tests = import ./tests;
}
