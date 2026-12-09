{
  package,
  context,
  lib,
  ...
}:
let
  tools = package.specification.base.tools;
in
context.mkSuite {
  inherit package;
  tests = {
    language = {
      script = ''
        result=$(${package}/bin/runhugs -98 ${./guards.hs})
        test "$result" = '[12,-1,5,7,18,4,0,9,5,2]'
        printf '%s\n' 'module Main where' 'main = print (42 :: Int)' > Strict.hs
        test "$(${package}/bin/runhugs +98 Strict.hs)" = 42
        status=0
        ${package}/bin/runhugs +98 ${./guards.hs} > strict.log 2>&1 || status=$?
        test "$status" -ne 0
        ${tools.grep}/bin/grep -F 'pattern guards' strict.log >&2
        printf language-ok
      '';
      tools = [ tools.grep ];
      expected = "language-ok";
    };
    modules = {
      script = ''
        ${package}/bin/runhugs -98 ${./modules.hs}
        TZ=UTC0 ${package}/bin/runhugs -98 ${./time-primitives.hs}
      '';
      expected = "modules-ok";
    };
    ffi = {
      script = ''
        export PATH=${tools.coreutils}/bin
        cp ${./credentials.hsc} Credentials.hsc
        ${package}/bin/hsc2hs-hugs -D_GNU_SOURCE --cflag=-D_GNU_SOURCE -o Credentials.hs Credentials.hsc >&2
        test "$(${package}/bin/runhugs -98 Credentials.hs)" = True
        cp ${./ffi.hs} Main.hs
        ${package}/bin/ffihugs -98 '-i<stdlib.h>' Main.hs >&2
        ${package}/bin/runhugs -98 Main.hs
      '';
      expected = "42";
    };
  };
}
