{ package, context, ... }:
let
  pkg-config = package.specification.base.tools.pkg-config;
  expected = ''{"enabled":true,"value":0.1}'';
in
context.mkSuite {
  inherit package;
  libraries = [ package ];
  tests = {
    shared-consumer = {
      tools = [ pkg-config ];
      script = ''
        export PKG_CONFIG_LIBDIR=${package}/lib/pkgconfig
        test "$(pkg-config --modversion jansson)" = "${package.version}"
        "$CC" -Wall -Wextra -Werror ${./consumer.c} $(pkg-config --cflags --libs jansson) -o consumer
        ./consumer
      '';
      inherit expected;
    };
    static-consumer = {
      tools = [ pkg-config ];
      script = ''
        export PKG_CONFIG_LIBDIR=${package}/lib/pkgconfig
        "$CC" -Wall -Wextra -Werror $(pkg-config --cflags jansson) ${./consumer.c} \
          ${package}/lib/libjansson.a -o consumer
        ./consumer
      '';
      inherit expected;
    };
  };
}
