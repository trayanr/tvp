{ tvp, ... }:
let
  pname = "gradle";
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build-9.3.1-current.nix;
        deps = {
          jdk = tvp.packages.jdk_21;
          python = tvp.packages.python_3;
          unzip = tvp.packages.unzip;
          findutils = tvp.packages.findutils;
          sed = tvp.packages.gnused;
          ncurses5 = tvp.packages.ncurses_5_9.variants.termlib;
          ncurses6 = tvp.packages.ncurses_6_6.variants.termlib;
          runtimeCompiler = tvp.packages.gcc_16;
        };
        blob = {
          reason = "Pinned upstream Gradle distribution with its bundled Java bytecode and native service libraries.";
          needs = "Source Gradle bootstrap and a locked source dependency repository.";
          blocked.package = "gradle-from-source";
        };
      };
      releases = {
        "9.3.1" = "sha256-F/J3hn9pFNYbGqAu+rG6e7Q5rWUspIXNjKaEL8zsbkM=";
        "9.9.3" = "sha256-Wyg4m2zmxlH0sE19GQRi5DavypKC0WwsZGykFv2eJ0c=";
      };
    }
  ];
  testDeps = {
    grep = tvp.packages.gnugrep;
    sed = tvp.packages.gnused;
    findutils = tvp.packages.findutils;
  };
  family = tvp.lib.packages.mkFamily {
    inherit pname versionTable testDeps;
    source = tvp.lib.sources.directory {
      url = "https://services.gradle.org/distributions/";
      archive = "gradle-{version}-all.zip";
      discovery = {
        type = "json-index";
        url = "https://services.gradle.org/versions/all";
        selector = ".[] | select(.snapshot == false and .broken == false) | .version";
        include = version: builtins.match "[0-9]+([.][0-9]+)+" version != null;
      };
    };
    tests = import ./tests;
  };
  canonical = tvp.lib.packages.mkVersions family;
in
{
  recipes."gradle" = family;
  inherit canonical;
  inherit (family) instantiate;
  aliases = tvp.lib.packages.mkAliases { inherit pname versionTable canonical; };
}
