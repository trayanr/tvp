{ package, context, ... }:
let
  tools = package.specification.base.tools;
  host = package.specification.ghc;
  top = "${package}/${package.specification.sourceLayout.topDirectory}";
in
context.mkSuite {
  inherit package;
  tests = {
    interface = {
      tools = [ tools.grep ];
      script = ''
        ${host}/bin/ghc-bootstrap -B${top} --show-iface ${top}/libraries/base/GHC/Base.hi > base.iface
        for name in eqString 'unpackCString#' 'unpackFoldrCString#' 'unpackCStringUtf8#'; do
          ${tools.grep}/bin/grep -F "$name" base.iface >&2
        done
        test -s ${top}/libraries/base/GHC/Base.hc
        printf '%s\n' ghc-core-interfaces-ok
      '';
      expected = "ghc-core-interfaces-ok";
    };
    consumer = {
      tools = [ tools.grep ];
      script = ''
        cp ${./Consumer.hs} Consumer.hs
        ${host}/bin/ghc-bootstrap -B${top} -v0 -fno-implicit-prelude -C Consumer.hs -o Consumer.hc >&2
        test -s Consumer.hc
        test -s Consumer.hi
        ${host}/bin/ghc-bootstrap -B${top} --show-iface Consumer.hi > consumer.iface
        ${tools.grep}/bin/grep -F identity consumer.iface >&2
        printf '%s\n' ghc-core-interfaces-consumer-ok
      '';
      expected = "ghc-core-interfaces-consumer-ok";
    };
  };
}
