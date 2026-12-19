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
        export LC_ALL=C LANG=C TZ=UTC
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
        source_name='source with $dollar;quote'"'"' and spaces.hs'
        cp ${./Producer.hs} "$source_name"
        helper_name='preprocessor with ;$ metacharacters'
        cat > "$helper_name" <<'SH'
        #!${tools.bash}/bin/bash
        set -eu
        test "$#" -eq 3
        test "$1" = 'source with $dollar;quote'"'"' and spaces.hs'
        ${tools.coreutils}/bin/cp -- "$2" "$3"
        printf '%s\n' ok > argv-preserved
        SH
        chmod +x "$helper_name"
        ${ghc} -v0 -fno-implicit-prelude -C -F -pgmF "$PWD/$helper_name" \
          "$source_name" -o quoted.hc >&2
        test -s quoted.hc
        test "$(cat argv-preserved)" = ok
        printf '%s\n' ghc-bootstrap-frontend-ok
      '';
      expected = "ghc-bootstrap-frontend-ok";
    };
    binary = {
      tools = [ tools.python ];
      script = ''
        export LC_ALL=C LANG=C TZ=UTC
        cp ${./binary.hs} Main.hs
        ${sdk} Main -obinary-checks >&2
        ./binary-checks >&2
        ${tools.python}/bin/python3 -B ${./binary-wire.py}
      '';
      expected = "ghc-bootstrap-binary-ok";
    };
    reference = {
      tools = [
        tools.gnutar
        tools.gzip
        tools.diffutils
        tools.patch
      ];
      script = ''
        export LC_ALL=C LANG=C TZ=UTC
        mkdir bootstrap-reference
        tar -xzf ${package.specification.referenceSource} --strip-components=1 -C bootstrap-reference
        # Compare the exact static-type and provider-export adaptations.
        patch --batch --fuzz=0 -p1 < ${../patches/reference-boot-interfaces.patch} >&2
        patch --batch --fuzz=0 -p1 < ${../patches/reference-io-provider-exports.patch} >&2
        for tree in hsboot shims shims-ghc shims-h98; do
          diff -r "bootstrap-reference/ghc622/$tree" "${package}/lib/ghc-bootstrap/compatibility/$tree"
        done
        diff -r bootstrap-reference/common/shims '${package}/lib/ghc-bootstrap/compatibility/common'
        cmp bootstrap-reference/ghc622/stage1/stubs.h '${package}/include/ghc-bootstrap/stubs.h'
        cmp bootstrap-reference/LICENSE '${package}/share/licenses/ghc-bootstrap/Andrea-Bedini-BSD-3-Clause'
        test "$(cat '${package}/lib/ghc-bootstrap/package.conf')" = '[]'
        cp ${./scope.hs} Main.hs
        ${sdk} Main -oscope-check >&2
        ./scope-check >&2
        printf '%s\n' ghc-bootstrap-reference-ok
      '';
      expected = "ghc-bootstrap-reference-ok";
    };
  };
}
