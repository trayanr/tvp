{
  package,
  lib,
  context,
}:
let
  s = package.specification;
  rustc = package.tvp.declaredTestDependencies.rustc;
in
context.mkSuite {
  inherit package;
  tests = {
    version = {
      script = "cargo --version | ${s.gawk}/bin/awk '{print $2}' ";
      expected = package.version;
    };
    interfaces = {
      tools = [ s.grep ];
      script = ''
        for completion in etc/bash_completion.d/cargo share/zsh/site-functions/_cargo; do
          test -s "${package}/$completion"
        done
        for page in cargo cargo-build cargo-fetch cargo-vendor cargo-login cargo-info; do
          test -s "${package}/share/man/man1/$page.1"
        done
        for license in LICENSE-APACHE LICENSE-MIT LICENSE-THIRD-PARTY; do
          test -s "${package}/share/doc/cargo/$license"
        done
        cargo --version --verbose > capabilities
        ${s.grep}/bin/grep -Fq 'libgit2:' capabilities
        ${s.grep}/bin/grep -Fq 'libcurl:' capabilities
        ${s.grep}/bin/grep -Fq 'ssl:OpenSSL/' capabilities
        printf interfaces
      '';
      expected = "interfaces";
    };
    offline = {
      script = ''
        export CARGO_HOME="$PWD/cache" CARGO_NET_OFFLINE=true
        cargo new --vcs none --bin hello
        cd hello
        cargo run --offline --quiet
      '';
      expected = "Hello, world!";
      tools = [ rustc ];
    };
  };
}
