{
  lib,
  fetchGit ? null,
  familyContext ? null,
}:
let
  versions = import ./versions.nix { inherit lib; };
  tests = import ./tests.nix { inherit lib; };
  platforms = import ./platforms.nix { inherit lib; };
  packages = import ./packages.nix {
    inherit
      lib
      versions
      tests
      familyContext
      ;
  };
in
{
  inherit
    versions
    tests
    platforms
    packages
    ;
  steps = import ./build-steps.nix;
  sources = import ./sources { inherit lib; };
  upstreamTestIsolation = import ./upstream-test-isolation.nix { inherit lib; };
  recipeSplits = import ./recipe-splits.nix { inherit lib; };
  android = import ./android.nix { inherit lib; };
  php = import ./php.nix { inherit lib; };
  ruby = import ./ruby.nix { inherit lib fetchGit; };
  provenance = import ./provenance.nix { inherit lib; };
  graph = import ./graph.nix { inherit lib; };
  bases = import ./bases.nix { inherit lib platforms; };
  package = import ./package.nix { inherit lib packages; };
}
