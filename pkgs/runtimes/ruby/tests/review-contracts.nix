# Pure regressions for public tool overrides and header/runtime test binding.
{ pkgs, tvp }:
let
  inherit (pkgs) lib;
  sed = (import ../../../../bases/source-gnu { }).tools.sed;
  selectedSed = pkgs.runCommand "ruby-gnused-override-contract" { } ''
    mkdir -p "$out/bin"
    ln -s ${sed}/bin/sed "$out/bin/sed"
  '';
  overrideContract =
    package:
    let
      direct = package.override { gnused = selectedSed; };
      function = package.override (_: {
        gnused = selectedSed;
      });
      configure = lib.findFirst (s: s.name == "ruby.configure") null direct.buildSteps;
    in
    direct.drvPath == function.drvPath
    && direct.artifact.drvPath != package.artifact.drvPath
    && lib.hasInfix (builtins.unsafeDiscardStringContext "${selectedSed}/bin/sed") configure.run
    && builtins.all (p: p.tvp.deps.sed.drvPath == selectedSed.drvPath && p.drvPath == direct.drvPath) (
      [
        direct
        direct.out
        function
        function.out
      ]
      ++ direct.all
      ++ function.all
    );
  construction = tvp.canonical.ruby_3_3_12.override { openssl = tvp.packages.openssl_4_0_0; };
  runtime = construction.editRuntime (r: r // { openssl = tvp.packages.openssl_4_0_1; });
  compare = lib.findFirst (s: s.name == "test.compare") null runtime.tests.openssl.buildSteps;

  # Evaluate binding and inventory only. These empty manifests are never built.
  bundleFollows =
    ruby:
    let
      bundle = ruby.bundlerEnv {
        bundler = tvp.packages.bundler_2_5_20;
        gemfile = builtins.toFile "Gemfile" "";
        lockfile = builtins.toFile "Gemfile.lock" "";
        gemset = { };
      };
      matches =
        selected: selected.drvPath == ruby.drvPath && selected.__tvpSelection == ruby.__tvpSelection;
    in
    builtins.isString bundle.drvPath
    && matches bundle.ruby
    && matches bundle.bundler.tvp.deps.ruby
    && matches bundle.tvpInventory.packages.runtime;
  alias = tvp.packages.ruby_4;
  edited = alias.editSteps (
    tvp.lib.steps.insertAfter "ruby.relocate" [
      {
        name = "fixture.verify-ruby";
        run = ''test -x "$out/bin/ruby"'';
      }
    ]
  );
in
{
  canonicalGnusedOverride = overrideContract tvp.canonical.ruby_4_0_6;
  variantGnusedOverride = overrideContract tvp.packages.ruby_4_0_6.variants.build-steps;
  bundleSelections = builtins.all bundleFollows [
    tvp.canonical.ruby_4_0_6
    tvp.packages.ruby_4_0_6
    tvp.packages.ruby_4_0_6.variants.build-steps
    alias
    construction
    runtime
    (alias.edit (s: s // { doCheck = false; }))
    edited
    (edited.out.override { zlib = tvp.packages.zlib_1_3_1; })
  ];
  bundleOutputs = bundleFollows alias.out && builtins.all bundleFollows edited.all;
  constructionOpenSSLExpectation =
    runtime.artifact.drvPath == construction.artifact.drvPath
    && runtime.drvPath != construction.drvPath
    && runtime.tvp.deps.openssl.version == "4.0.1"
    && lib.hasInfix "expected='4.0.0 f6f6ead0bd85c312'" compare.run
    && !(lib.hasInfix "expected='4.0.1 f6f6ead0bd85c312'" compare.run);
}
