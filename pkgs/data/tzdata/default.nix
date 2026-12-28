{ tvp, ... }:
tvp.lib.package {
  pname = "tzdata";

  versions = [
    {
      builder = ./build.nix;
      releases."2026f" = "sha256-NXgp46FqeCJNI/GuIydwTB2h/TX2dpp6rAaCdV+5Ano=";
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://data.iana.org/time-zones/releases/";
    archive = "tzdb-{version}.tar.lz";
    discovery.include = version: builtins.match "[0-9]{4}[a-z]+" version != null;
  };
  tests = import ./tests.nix;
}
