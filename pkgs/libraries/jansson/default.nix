{ tvp, ... }:
tvp.lib.package {
  pname = "jansson";

  versions = [
    {
      builder = ./build.nix;
      releases."2.15.1" = "sha256-DHEU3AstIqZwckoflZIgKdcHfBnb95pYTLgITS8mfy8=";
    }
  ];

  source = tvp.lib.sources.archive {
    url =
      version:
      "https://github.com/akheron/jansson/releases/download/v${version}/jansson-${version}.tar.gz";
    discovery = {
      type = "git-tags";
      url = "https://github.com/akheron/jansson";
      prefix = "v";
      include = version: builtins.match "[0-9]+([.][0-9]+)+" version != null;
    };
  };
  tests = import ./tests;
}
