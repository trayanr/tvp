{ tvp, ... }:
tvp.lib.package {
  pname = "openldap";

  versions = [
    {
      builder = ./build.nix;
      deps.openssl = tvp.packages.openssl_3;
      releases."2.6.16" = "sha256-jYRSvD9Wqno5LGLdN3cz+D0TFO7WxS/kQChDmju03xg=";
    }
  ];

  source = tvp.lib.sources.directory {
    url = "https://www.openldap.org/software/download/OpenLDAP/openldap-release/";
    archive = "openldap-{version}.tgz";
  };
  tests = import ./tests.nix;
}
