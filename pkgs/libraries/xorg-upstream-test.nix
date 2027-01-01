# Private upstream validation. No validation producer feeds the installed artifact.
name:
{
  package,
  context,
  ...
}:
let
  d = package.specification;
  steps = import ../../lib/build-steps.nix;
  environment = d.base.environment d.environment;
  make = ''${d.base.tools.gnumake}/bin/make -j"$NIX_BUILD_CORES" SHELL=${d.bash}/bin/bash'';
  prefix = (steps.partition package.buildSteps).first;
  # Include archive indexing in the private build.
  production = builtins.filter (
    s:
    !(builtins.elem s.name [
      "${name}.install"
      "${name}.receipt"
    ])
  ) prefix;
in
(context.mkTest {
  inherit package;
  name = "upstream";
  scope = "upstream";
  script = "printf upstream-pass";
  expected = "upstream-pass";
}).edit
  (
    s:
    s
    // {
      outputs = d.outputs;
      plan =
        if d.doCheck then
          production
          ++ [
            (
              environment
              // {
                name = "${name}.check";
                cwd = "source";
                run = ''
                  ${make} check
                  mkdir -p "$out"
                  printf upstream-pass > "$out/result"
                '';
              }
            )
          ]
        else
          [
            {
              name = "${name}.check-disabled";
              run = ''mkdir -p "$out"; printf disabled > "$out/result"'';
            }
          ];
    }
  )
