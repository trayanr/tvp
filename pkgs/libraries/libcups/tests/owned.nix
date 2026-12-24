{
  package,
  lib,
  context,
}:
let
  tools = (package.specification.base.tools or { }) // {
    binutils = package.specification.base.compiler.bintools;
  };
  p = package;
  d = p.specification;
in
context.mkSuite {
  inherit package;
  tools = [
    d.pkg-config
    tools.binutils
    tools.grep
  ];
  libraries = [ p ];
  tests = {
    client-profile = {
      script = "cc ${./fixtures/client-profile.c} -lcups -o client-profile; ./client-profile";
      expected = "uri-options-raster";
    };
    consumer = {
      script = ''
        cc $(${p}/bin/cups-config --cflags) ${./fixtures/consumer.c} $(${p}/bin/cups-config --ldflags --libs) -o consumer
        ./consumer
      '';
      expected = p.version;
    };
    discovery-profile = {
      script = ''
        test "$(pkg-config --modversion cups)" = ${p.version}
        cc $(pkg-config --cflags cups) ${./fixtures/consumer.c} $(pkg-config --libs cups) -o consumer
        ${
          if d.krb5 == null then
            "./consumer"
          else
            ''
              LD_BIND_NOW=1 LD_DEBUG=libs ./consumer 2>loaded
              grep -F 'calling init: ${d.krb5}/lib/libgssapi_krb5.so' loaded >/dev/null
            ''
        }
        readelf -d ${p}/lib/libcups.so.2 > dynamic
        for dependency in libssl.so libcrypto.so libz.so libdns_sd.so; do
          grep -F "$dependency" dynamic >/dev/null
        done
        test ! -e ${p}/sbin/cupsd
        ${if d.installStatic then "test -s ${p}/lib/libcups.a" else "test ! -e ${p}/lib/libcups.a"}
      '';
      expected = p.version;
    };
    helper-path = {
      script = ''
        export PATH=${d.coreutils}/bin
        test "$(${p}/bin/cups-config --version)" = ${p.version}
        ${p}/bin/cups-config --cflags --ldflags --libs >/dev/null
        test "$(${p}/bin/cups-config --datadir)" = ${p}/share/cups
        test "$(${p}/bin/cups-config --serverroot)" = ${p}/etc/cups
        printf '%s\n' helper-bounded-path
      '';
      # Use the installed absolute path after removing the package from PATH.
      expected = "helper-bounded-path";
    };
  }
  // lib.optionalAttrs d.installStatic {
    static-client = {
      script = ''
        test -s ${p}/lib/libcupsimage.a
        cc $(${p}/bin/cups-config --cflags) ${./fixtures/client-profile.c} \
          $(${p}/bin/cups-config --ldflags --static --libs) -o static-client
        readelf -d ./static-client > dynamic
        if grep -Fq 'libcups.so' dynamic; then
          exit 1
        fi
        ./static-client
      '';
      expected = "uri-options-raster";
    };
  };
}

// {
  upstream = import ./upstream.nix { inherit package lib context; };
}
