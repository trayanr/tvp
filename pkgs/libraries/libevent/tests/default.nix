{
  package,
  lib,
  context,
}:
let
  inherit (package.specification.base) tools;
  inherit (package.tvp.deps) openssl;
  pkgConfig = ''
    export PKG_CONFIG_PATH=
    export PKG_CONFIG_LIBDIR=${package}/lib/pkgconfig
  '';
in
context.mkSuite {
  inherit package;
  libraries = [ package ];
  tests = {
    event-dispatch = {
      tools = [
        tools.coreutils
        tools.pkg-config
      ];
      script = ''
        ${pkgConfig}
        for module in libevent libevent_core libevent_extra libevent_pthreads; do
          test "$(pkg-config --modversion "$module")" = "${package.version}"
        done
        flags=$(pkg-config --cflags --libs libevent_core libevent_extra libevent_pthreads)
        "$CC" -Wall -Wextra -Werror ${./fixtures/dispatch.c} $flags -o dispatch
        timeout --kill-after=5s 20s ./dispatch
      '';
      expected = "${package.version}-stable";
    };
    static-dispatch = {
      tools = [
        tools.cmake
        tools.coreutils
        tools.ninja
      ];
      script = ''
        cp ${./fixtures/dispatch.c} dispatch.c
        cp ${./fixtures/rpc.c} rpc.c
        cat > message.rpc <<'RPC'
        struct tvp_message {
          string value = 1;
        }
        RPC
        timeout --kill-after=5s 20s ${package}/bin/event_rpcgen.py --quiet message.rpc message.h message.gen.c
        test -s ${package}/share/doc/libevent/html/index.html
        set -- ${package}/share/man/man3/*.3
        test -s "$1"

        cat > CMakeLists.txt <<'CMAKE'
        cmake_minimum_required(VERSION 3.20)
        project(libevent_consumer LANGUAGES C)
        set(LIBEVENT_STATIC_LINK TRUE)
        find_package(Libevent ${package.version} EXACT CONFIG REQUIRED COMPONENTS core extra pthreads)
        foreach(component IN ITEMS core extra pthreads)
          get_target_property(link_type libevent::''${component} TYPE)
          if(NOT link_type STREQUAL "STATIC_LIBRARY")
            message(FATAL_ERROR "Libevent component ''${component} must be a static archive")
          endif()
        endforeach()
        add_executable(dispatch dispatch.c)
        target_link_libraries(dispatch PRIVATE libevent::pthreads libevent::extra libevent::core)
        add_executable(rpc rpc.c message.gen.c)
        target_link_libraries(rpc PRIVATE libevent::extra)
        CMAKE
        cmake -S . -B build -G Ninja -DCMAKE_MAKE_PROGRAM=${tools.ninja}/bin/ninja \
          -DCMAKE_C_COMPILER="$CC" -DLibevent_DIR=${package}/lib/cmake/libevent >&2
        cmake --build build --parallel "$NIX_BUILD_CORES" >&2
        timeout --kill-after=5s 20s ./build/dispatch
        timeout --kill-after=5s 20s ./build/rpc
      '';
      expected = "${package.version}-stable\nrpc-round-trip";
    };
    openssl-bufferevent = {
      libraries = [
        package
        openssl
      ];
      tools = [
        tools.coreutils
        tools.pkg-config
        openssl
      ];
      script = ''
        ${pkgConfig}
        export PKG_CONFIG_LIBDIR="$PKG_CONFIG_LIBDIR:${lib.getDev openssl}/lib/pkgconfig"
        test "$(pkg-config --modversion libevent_openssl)" = "${package.version}"
        pkg-config --exists 'libevent_openssl >= 2.0.8'
        flags=$(pkg-config --cflags --libs libevent_openssl openssl)
        "$CC" -Wall -Wextra -Werror ${./fixtures/tls.c} $flags -o tls
        timeout --kill-after=5s 20s openssl req -config /dev/null -x509 \
          -newkey rsa:2048 -noenc -keyout key.pem -out cert.pem -days 1 \
          -subj /CN=localhost -addext 'subjectAltName=DNS:localhost' >&2
        timeout --kill-after=5s 20s ./tls
      '';
      expected = "tls-round-trip";
    };
  };
}
