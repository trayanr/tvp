{
  package,
  context,
  lib,
}:
let
  pkg-config = package.specification.base.tools.pkg-config;
in
context.mkSuite {
  inherit package;
  libraries = [ package ];
  tests = {
    consumer = {
      tools = [ pkg-config ];
      script = ''
        "$CC" ${./consumer.c} $(pkg-config --cflags --libs libsodium) -o consumer
        ./consumer
      '';
      expected = package.version;
    };
    static-consumer = {
      tools = [ pkg-config ];
      script = ''
        "$CC" ${./consumer.c} $(pkg-config --cflags libsodium) \
          -Wl,-Bstatic $(pkg-config --static --libs libsodium) -Wl,-Bdynamic -o consumer
        ./consumer
      '';
      expected = package.version;
    };
  }
  // lib.optionalAttrs (lib.versionAtLeast package.version "1.0.23") {
    signature-api = {
      tools = [ pkg-config ];
      script = ''
        "$CC" ${./signature-api.c} $(pkg-config --cflags --libs libsodium) -o signature-api
        ./signature-api
      '';
      expected = "ML-DSA-44 and SLH-DSA-SHA2-128s";
    };
  };
}
