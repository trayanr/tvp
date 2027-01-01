{ tvp, ... }:
tvp.lib.package {
  pname = "sqliteodbc";

  versions = [
    {
      builder = ./build.nix;
      deps = {
        file = tvp.packages.file;
        sqlite = tvp.packages.sqlite_3;
        unixodbc = tvp.packages.unixodbc;
      };
      releases."0.99991" = "sha256-TZStuNPN4fqUoorrDfzHvnMUW8383z1eIlQ02zHcilw=";
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://ch-werner.hier-im-netz.de/sqliteodbc/";
    archive = "sqliteodbc-{version}.tar.gz";
  };
  tests = import ./tests.nix;
}
