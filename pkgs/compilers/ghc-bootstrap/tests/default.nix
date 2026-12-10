{ package, context, ... }:
let
  tools = package.specification.base.tools;
  core = package.tvp.declaredTestDependencies.coreInterfaces;
  ghc = "${package}/bin/ghc-bootstrap -B${core}/${core.specification.sourceLayout.topDirectory}";
  sdk = "${package}/bin/mhs-ghc-bootstrap";
  compile = file: output: ''
    ${ghc} -v0 -fno-implicit-prelude -C '${file}' -o '${output}' >&2
  '';
in
context.mkSuite {
  inherit package;
  tests = {
    frontend = {
      tools = [
        tools.grep
        core
      ];
      script = ''
        test "$(${ghc} --numeric-version)" = '6.2.2'
        cp ${./Producer.hs} Producer.hs
        cp ${./Consumer.hs} Consumer.hs
        cp ${./Invalid.hs} Invalid.hs
        mkdir 'compiler tmp'
        (
          export TMPDIR="$PWD/compiler tmp"
          ${compile "Producer.hs" "Producer.hc"}
        )
        test -s Producer.hc
        test -s Producer.hi
        (
          unset TMPDIR
          ${compile "Consumer.hs" "Consumer.hc"}
        )
        test -s Consumer.hc
        test -s Consumer.hi
        ${ghc} --show-iface Producer.hi > producer.iface
        ${tools.grep}/bin/grep -F 'choose' producer.iface >&2
        ${ghc} --show-iface Consumer.hi > consumer.iface
        ${tools.grep}/bin/grep -F 'result' consumer.iface >&2
        if ${ghc} -v0 -fno-implicit-prelude -C Invalid.hs -o Invalid.hc >invalid.stdout 2>invalid.stderr; then
          printf '%s\n' 'GHC accepted Int# where Char# was required' >&2
          exit 1
        fi
        test -s invalid.stderr
        cat invalid.stderr >&2
        for flag in '-H16m' '-Rghc-timing'; do
          if ${ghc} "$flag" --numeric-version >flag.stdout 2>flag.stderr; then
            printf '%s\n' "unsupported host RTS flag succeeded: $flag" >&2
            exit 1
          fi
          ${tools.grep}/bin/grep -F 'MicroHs-hosted construction profile' flag.stderr >&2
        done
        printf '%s\n' ghc-bootstrap-frontend-ok
      '';
      expected = "ghc-bootstrap-frontend-ok";
    };
    host-interfaces = {
      tools = [
        tools.python
        core
      ];
      script = ''
        cp ${./core.hs} Main.hs
        ${sdk} Main -ocore-checks >&2
        ./core-checks binary-buffer >&2
        source_name='source with $dollar;quote'"'"' and spaces.hs'
        cp ${./Producer.hs} "$source_name"
        helper_name='preprocessor with ;$ metacharacters'
        printf '%s\n' '#!${tools.python}/bin/python3' > "$helper_name"
        cat ${./preprocessor.py} >> "$helper_name"
        chmod +x "$helper_name"
        ${ghc} -v0 -fno-implicit-prelude -C -F -pgmF "$PWD/$helper_name" \
          "$source_name" -o quoted.hc >&2
        test -s quoted.hc
        test "$(cat argv-preserved)" = ok
        printf '%s\n' ghc-bootstrap-host-interfaces-ok
      '';
      expected = "ghc-bootstrap-host-interfaces-ok";
    };
    binary = {
      tools = [ tools.python ];
      script = ''
        cp ${./binary.hs} Main.hs
        ${sdk} Main -obinary-checks >&2
        ./binary-checks >&2
        ${tools.python}/bin/python3 -B ${./binary-wire.py}
      '';
      expected = "ghc-bootstrap-binary-ok";
    };
  };
}
