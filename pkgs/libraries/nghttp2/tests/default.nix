{
  package,
  lib,
  context,
}:

let
  hpackTools = package.specification.buildFeatures.hpackTools or false;
  inherit (package.specification.base) tools;
  mkSuite =
    args:
    context.mkSuite {
      inherit package;
      libraries = [ package ];
      tests = builtins.mapAttrs (
        _: test:
        (builtins.removeAttrs test [ "extraInputs" ])
        // {
          tools =
            (test.tools or [ ])
            ++ (test.extraInputs or [ ])
            ++ [
              package.specification.gawk or package.specification.base.tools.gawk
              package.specification.grep or package.specification.base.tools.grep
              package.specification.sed or package.specification.base.tools.sed
            ];
        }
      ) args.tests;
    };
in
mkSuite {
  inherit package;
  tests = {
    hpack = {
      script = "cc -I${package}/include ${./fixtures/hpack.c} -L${package}/lib -lnghttp2 -o hpack; ./hpack";
      expected = package.version;
      extraInputs = [ package.tvp.cc ];
    };
  }
  // lib.optionalAttrs (package ? testContext) {
    installed-provider = {
      script = ''
        set -euo pipefail
        export PKG_CONFIG_LIBDIR=${package}/lib/pkgconfig
        test "$(pkg-config --modversion libnghttp2)" = ${lib.escapeShellArg package.version}
        flags=$(pkg-config --cflags --libs libnghttp2)
        cc -Wall -Wextra -Werror ${./fixtures/hpack.c} $flags -o shared
        cc -Wall -Wextra -Werror -I${package}/include ${./fixtures/hpack.c} ${package}/lib/libnghttp2.a -o archive
        test "$(env -i ./shared)" = ${lib.escapeShellArg package.version}
        test "$(env -i ./archive)" = ${lib.escapeShellArg package.version}
        env -i LD_DEBUG=libs ./shared > /dev/null 2> loader
        grep -F 'calling init: ${package}/lib/libnghttp2.so.14' loader >&2
        ${lib.optionalString (!hpackTools) ''test -z "$(ls -A ${package}/bin)"''}
        echo ok
      '';
      expected = "ok";
      extraInputs = [
        package.tvp.cc
        package.tvp.deps.pkg-config
      ];
    };
  }
  // lib.optionalAttrs hpackTools {
    hpack-tools = {
      script = ''
        set -euo pipefail
        timeout --kill-after=5s 20s ${package}/bin/deflatehd <<'JSON' \
          | timeout --kill-after=5s 20s ${package}/bin/inflatehd > decoded.json
        {"context":"request","cases":[{"headers":[{":method":"GET"},{":path":"/"},{"x-test":"tvp"}]}]}
        JSON
        python3 -B - <<'PY'
        import json

        with open("decoded.json") as output:
            cases = json.load(output)["cases"]
        assert len(cases) == 1, cases
        assert cases[0]["wire"], cases
        assert cases[0]["headers"] == [{":method": "GET"}, {":path": "/"}, {"x-test": "tvp"}], cases
        print("ok")
        PY
      '';
      expected = "ok";
      extraInputs = [
        tools.coreutils
        tools.python
      ];
    };
  };
}

// lib.optionalAttrs (package.specification.upstreamCheck.enabled or false) {
  upstream = context.mkUpstream { inherit package; };
}
