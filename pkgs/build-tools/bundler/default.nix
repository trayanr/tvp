{ pkgs, tvp }:
tvp.lib.package {
  pname = "bundler";

  versions = [
    {
      builder = ./build-1.17.3.nix;
      deps.ruby = tvp.packages.ruby_2;
      releases = {
        "1.17.3" = "sha256-vEv3W1SLJ0UaqfRDsYxGpzndIq1596X5C0hTdqZ9w1I=";
        "2.1.2" = "sha256-o9icmn+/6TZFEsrBC8jcT5w3DkE3XAPNNsrTHu9vuWE=";
      };
    }
    {
      builder = ./build-1.17.3.nix;
      deps.ruby = tvp.packages.ruby_3;
      releases."2.5.11" = "sha256-3XhL/lODSzmlbmQtvG4eyhmi5kVOTVOZTLcpgAWsTC4=";
    }
    {
      builder = ./build-1.17.3.nix;
      deps.ruby = tvp.packages.ruby_3;
      opts.offlineControls = true;
      releases."2.5.20" = "sha256-g7zLXMxFbjRwiaoFMY7NJ7uYQMqmTtFsFwO1DUmwq5Q=";
    }
  ];

  packageMeta.security = {
    schema = 1;
    purl = "pkg:gem/bundler";
    osv = {
      ecosystem = "RubyGems";
      name = "bundler";
    };
  };

  source = tvp.lib.sources.directory {
    url = "https://rubygems.org/gems/";
    archive = "bundler-{version}.gem";
    discovery = {
      type = "rubygems";
      url = "https://rubygems.org/api/v1/versions/bundler.json";

      include =
        version:
        !(
          pkgs.lib.hasInfix "pre" version
          || pkgs.lib.hasInfix "rc" version
          || pkgs.lib.hasInfix "beta" version
        );
    };
  };
  tests = import ./tests;
  testDeps = {
    ruby = tvp.packages.ruby_3;
    libyaml = tvp.packages.libyaml;
    alternateYaml = tvp.lib.packages.withConstraint {
      reason = "Older LibYAML provider for the runtime rebinding control; deliberately distinct from the default library.";
    } tvp.packages.libyaml_0_2_4;
    sourceCompiler = tvp.bases.gcc_16.full.compiler;
  };
}
