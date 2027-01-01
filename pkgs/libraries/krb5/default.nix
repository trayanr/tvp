{ pkgs, tvp }:
tvp.lib.package {
  pname = "krb5";

  versions = [
    {
      builder = ./build.nix;
      deps = {
        bison = tvp.packages.bison;
        keyutils = tvp.packages.keyutils_1;
        openssl = tvp.packages.openssl_3_0;
      };
      releases."1.21.3" = "sha256-t6TNXq1n+wi5gLIavRUP9yF+heoyDJ7QxtrdMEhArTU=";
    }
  ];

  source = tvp.lib.sources.archive {
    url =
      version:
      "https://kerberos.org/dist/krb5/${pkgs.lib.versions.majorMinor version}/krb5-${version}.tar.gz";
    discovery = {
      type = "git-tags";
      url = "https://github.com/krb5/krb5.git";
      normalise =
        tag:
        let
          match = builtins.match "krb5-([0-9]+([.][0-9]+)+)-final" tag;
        in
        if match == null then null else builtins.head match;
      # MIT lists this tarball as withdrawn in its historical releases.
      include = version: version != "1.22";
    };
  };
  tests = import ./tests;
}
