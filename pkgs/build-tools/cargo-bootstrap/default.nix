{ tvp, ... }:
let
  testDeps = {
    rustc = tvp.packages.rustc_1;
  };
in
tvp.lib.package {
  pname = "cargo-bootstrap";
  inherit testDeps;

  versions = [
    {
      builder = ./build-1.97.1-current.nix;
      deps = {

        runtimeLibc = tvp.packages.glibc_2;
        runtimeCompiler = tvp.packages.gcc_16;
      };
      blob = {
        reason = "Cargo component of the pinned upstream Rust binary distribution; needed to build vendored Rust dependencies before TVP has a source Cargo bootstrap chain.";
        needs = "Source-built Cargo and a source Rust compiler bootstrap chain.";
        blocked.package = "cargo-from-source";
      };
      releases = {
        "1.97.1" = "sha256-tM28fMaw7gomZrGHJ2n9sq2Dk7KLY5UvZJO0tADkgys=";
        "1.100.1" = "sha256-ll0VTqGT+PRGSCtie/Y2aQkj6gWs68laVP/JVFBl7ZY=";
      };
    }
  ];

  source = tvp.lib.sources.archive {
    url =
      version:
      let
        # Retain earlier bootstrap inputs. New releases use the official
        # Cargo component; its payload matches the parent Rust distribution.
        component = if builtins.compareVersions version "1.100.1" < 0 then "rust" else "cargo";
      in
      "https://static.rust-lang.org/dist/${component}-${version}-x86_64-unknown-linux-gnu.tar.gz";
    discovery = {
      # Cargo is bundled in this exact Rust distribution.
      type = "git-tags";
      url = "https://github.com/rust-lang/rust";
      include = version: builtins.match "[0-9]+\\.[0-9]+\\.[0-9]+" version != null;
    };

  };
  tests = import ./tests;
}
