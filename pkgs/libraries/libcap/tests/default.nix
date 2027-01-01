{
  package,
  lib,
  context,
}:
let
  inherit (package.tvp) declaredDependencies declaredTestDependencies features;
  inherit (package.specification.base.tools) coreutils grep patchelf;
  version = lib.escapeShellArg package.version;
  pam = declaredDependencies.libpam;
in
context.mkSuite {
  inherit package;
  tools = [ coreutils ];
  libraries = [ package ];
  tests = {
    pkg-config-consumer = {
      tools = [ declaredTestDependencies.pkg-config ];
      script = ''
        export PKG_CONFIG_PATH= PKG_CONFIG_LIBDIR="${package}/lib/pkgconfig"
        for library in libcap libpsx; do
          test "$(pkg-config --modversion "$library")" = ${version}
          test "$(pkg-config --variable=libdir "$library")" = "${package}/lib"
          test "$(pkg-config --variable=includedir "$library")" = "${package}/include"
        done
        "$CC" ${./fixtures/consumer.c} $(pkg-config --cflags --libs libcap libpsx) \
          -Wl,-rpath,"${package}/lib" -o shared
        "$CC" ${./fixtures/consumer.c} $(pkg-config --cflags libcap libpsx) \
          "${package}/lib/libcap.a" "${package}/lib/libpsx.a" -pthread -o static
        timeout --kill-after=2s 10s ./shared
        timeout --kill-after=2s 10s ./static
        printf 'libcap and libpsx'
      '';
      expected = "libcap and libpsx";
    };
    cli = {
      tools = [
        grep
        patchelf
      ];
      script = ''
        test "$("${package}/bin/capsh" --decode=1)" = '0x0000000000000001=cap_chown'
        touch plain-file
        test "$("${package}/bin/getcap" -v plain-file)" = 'plain-file'
        test "$("${package}/bin/setcap" -v = plain-file)" = 'plain-file: OK'
        "${package}/bin/getpcaps" "$$" > capabilities
        grep -Fq "$$: " capabilities

        for tool in capsh getcap getpcaps setcap; do
          patchelf --print-needed "${package}/bin/$tool" > needed
          ${
            if features.dynamicTools then
              "grep -Fxq libcap.so.2 needed"
            else
              "if grep -Fxq libcap.so.2 needed; then exit 1; fi"
          }
        done

        "${package}/lib/libcap.so" --summary > libcap-summary
        grep -Fq "shared library version: libcap-${package.version}." libcap-summary
        grep -Fq 'Number of cap values known to:' libcap-summary
        "${package}/lib/libpsx.so" > libpsx-summary
        grep -Fq "shared library version: libpsx-${package.version}." libpsx-summary
        test -s "${package}/share/man/man1/capsh.1"
        printf 'libcap tools'
      '';
      expected = "libcap tools";
    };
  }
  // lib.optionalAttrs (features.pam || features.go) {
    integrations = {
      tools =
        [ grep ]
        ++ lib.optional features.pam declaredTestDependencies.pkg-config
        ++ lib.optional features.go declaredTestDependencies.go;
      libraries = [ package ] ++ lib.optional features.pam pam;
      script = ''
        ${lib.optionalString features.pam ''
          export PKG_CONFIG_PATH= PKG_CONFIG_LIBDIR="${pam}/lib/pkgconfig"
          mkdir pam.d
          printf '%s\n' \
            'auth required ${package}/lib/security/pam_cap.so config=${package}/etc/security/capability.conf' \
            > pam.d/tvp-cap
          "$CC" ${./fixtures/pam.c} $(pkg-config --cflags --libs pam) \
            -Wl,-rpath,"${pam}/lib" -o pam-consumer
          timeout --kill-after=2s 10s ./pam-consumer
        ''}
        ${lib.optionalString features.go ''
          timeout --kill-after=2s 10s "${package}/bin/captree" -depth 1 -color=false "$$" > capability-tree
          grep -Fq "($$)" capability-tree
          mkdir go-consumer
          cd go-consumer
          cp ${./fixtures/main.go} main.go
          module_root="${package}/share/gocode/src/kernel.org/pub/linux/libs/security/libcap"
          cat > go.mod <<EOF
          module tvp/libcap-consumer

          go 1.16

          require (
            kernel.org/pub/linux/libs/security/libcap/cap v1.${package.version}
            kernel.org/pub/linux/libs/security/libcap/psx v1.${package.version}
          )
          replace kernel.org/pub/linux/libs/security/libcap/cap => $module_root/cap
          replace kernel.org/pub/linux/libs/security/libcap/psx => $module_root/psx
          EOF
          export CGO_ENABLED=0 GOENV=off GOFLAGS= GOWORK=off GOTOOLCHAIN=local GOPROXY=off GOSUMDB=off
          export GOCACHE="$PWD/cache" GOPATH="$PWD/gopath" GOMAXPROCS="''${NIX_BUILD_CORES:-0}"
          timeout --kill-after=5s 180s go build -mod=mod -o consumer .
          timeout --kill-after=2s 10s ./consumer
        ''}
        printf 'libcap integrations'
      '';
      expected = "libcap integrations";
    };
  };
}
