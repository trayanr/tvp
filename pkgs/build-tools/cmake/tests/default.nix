{
  package,
  lib,
  context,
}:
let
  deps = package.tvp.deps;
  ninja = package.tvp.declaredTestDependencies.ninja;
  source = ./fixtures;
  consumer = generator: program: ''
    cmake -S ${source} -B build -G '${generator}' -DCMAKE_MAKE_PROGRAM=${program} \
      -DCMAKE_INSTALL_PREFIX="$PWD/installed" -DCMAKE_INSTALL_LIBDIR=lib >&2
    cmake --build build --parallel "$NIX_BUILD_CORES" >&2
    ctest --test-dir build --output-on-failure >&2
    cmake --install build >&2
    env -i installed/bin/answer
  '';
in
context.mkSuite {
  inherit package;
  tools = [
    package.specification.gnumake
    package.specification.gawk
    package.specification.grep
    ninja
  ];
  libraries = [ deps.zlib ];
  tests = {
    profile = {
      script = "test -s ${
        (import ./current-native-profile.nix {
          inherit package lib context;
        }).evidence
      }/success.json; printf qualified";
      expected = "qualified";
    };
    version = {
      script = "cmake --version | head -1 | awk '{print $3}' ";
      expected = package.version;
    };
    make = {
      script = consumer "Unix Makefiles" "${package.specification.gnumake}/bin/make";
      expected = "42";
    };
    ninja = {
      script = consumer "Ninja" "${ninja}/bin/ninja";
      expected = "42";
    };
    archives = {
      script = ''
        cmake -S ${source} -B build -G 'Unix Makefiles' -DCMAKE_MAKE_PROGRAM=${package.specification.gnumake}/bin/make >&2
        cmake --build build --parallel "$NIX_BUILD_CORES" >&2
        ctest --test-dir build --output-on-failure >&2
        cd build
        for generator in TGZ TBZ2 TXZ TZST; do
          cpack -G "$generator" >&2
        done
        for archive in answer-1.0.0-Linux.tar.*; do
          cmake -E tar tf "$archive" | grep -E '/bin/answer$' >&2
          mkdir unpack
          (cd unpack; cmake -E tar xf "../$archive")
          test "$(env -i LD_LIBRARY_PATH="$PWD/unpack/answer-1.0.0-Linux/lib" unpack/answer-1.0.0-Linux/bin/answer)" = 42
          rm -rf unpack
        done
        printf 42
      '';
      expected = "42";
    };
    modules = {
      script = ''
        printf 'include(CMakeParseArguments)\nmessage(STATUS "ROOT=''${CMAKE_ROOT}")\n' > probe.cmake
        env -i ${package}/bin/cmake -P probe.cmake | grep -Fx -- '-- ROOT=${package}/share/cmake-${lib.versions.majorMinor package.version}' >&2
        env -i ${package}/bin/ctest --version >&2
        env -i ${package}/bin/cpack --version >&2
        printf installed
      '';
      expected = "installed";
    };
  }
  // lib.optionalAttrs (deps ? ncurses) {
    curses = {
      script = ''
        if ! env -i LD_DEBUG=libs ${package}/bin/ccmake --version > version 2> loader; then
          cat loader >&2
          exit 1
        fi
        grep -Fx 'ccmake version ${package.version}' version >&2
        grep -F 'calling init: ${deps.ncurses}/lib/libncursesw.so' loader >&2
        grep -F 'calling init: ${deps.ncurses}/lib/libformw.so' loader >&2
        printf ccmake
      '';
      expected = "ccmake";
    };
  }
  // lib.optionalAttrs (deps ? curl) {
    curl-provider = {
      script = ''
        if ! env -i LD_DEBUG=libs ${package}/bin/cmake --version > version 2> loader; then
          cat loader >&2
          exit 1
        fi
        grep -F 'calling init: ${deps.curl}/lib/libcurl.so' loader >&2
        printf libcurl
      '';
      expected = "libcurl";
    };
  }
  // lib.optionalAttrs (lib.versionAtLeast package.version "4.5") {
    apk = import ./apk.nix { inherit package lib; };
  };
}

// {
  constructor = import ../../current-frontend-contract.nix { inherit package lib context; };
}
