{ pkgs, tvp }:
tvp.lib.package {
  pname = "lz4";

  versions = [
    {
      builder = ./build.nix;
      releases."1.11.1" = "sha256-aD/tCKhErQEhljgeQLrfgMC75JYpWXYUFtQcnmfXfsc=";
    }
  ];

  source = tvp.lib.sources.archive {
    url = version: "https://github.com/lz4/lz4/releases/download/v${version}/lz4-${version}.tar.gz";
    discovery = {
      type = "git-tags";
      url = "https://github.com/lz4/lz4";
      normalise =
        tag:
        if builtins.match "v[0-9]+\\.[0-9]+\\.[0-9]+" tag == null then
          null
        else
          pkgs.lib.removePrefix "v" tag;
    };
  };
  tests = import ./tests.nix;
}
