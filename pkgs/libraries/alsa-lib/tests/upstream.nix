# Private upstream validation. No validation producer feeds the installed artifact.
{
  package,
  lib,
  context,
}:
let
  d = package.specification;
  tools = (package.specification.base.tools or { }) // {
    binutils = package.specification.base.compiler.bintools;
  };

  steps = import ../../../../lib/build-steps.nix;
  environment = d.base.environment d.environment;
  make = ''${tools.gnumake}/bin/make -j"$NIX_BUILD_CORES" SHELL=${d.bash}/bin/bash'';
  production = steps.through "alsa-lib.build" package.buildSteps;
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
      plan = production ++ [
        (
          environment
          // {
            name = "alsa-lib.check";
            cwd = "source";
            run = ''
              ${make} check
              mkdir -p "$out"
              printf upstream-pass > "$out/result"
            '';
          }
        )
      ];
    }
  )
