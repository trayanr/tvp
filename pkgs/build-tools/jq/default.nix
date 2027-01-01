{ tvp, ... }:
tvp.lib.package {
  pname = "jq";

  versions = [
    {
      builder = ./build.nix;
      deps.oniguruma = tvp.packages.oniguruma_6_9;
      releases."1.8.2" = "sha256-cbjW6PX+gfbG0NEQ44kiUfbOdu0JWr0xXibm4Rk6868=";
    }
  ];

  source = tvp.lib.sources.archive {
    url = version: "https://github.com/jqlang/jq/releases/download/jq-${version}/jq-${version}.tar.gz";
    discovery = {
      type = "git-tags";
      url = "https://github.com/jqlang/jq.git";
      prefix = "jq-";
      include = version: builtins.match "[0-9]+([.][0-9]+)+" version != null;
    };
  };
  tests = import ./tests.nix;
}
