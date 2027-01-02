{
  tvp,
  lib,
  base,
  src,
  version,
  doxygen,
  openssl,
  python,
  patches ? [ ],
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  cmakeExe = "${tools.cmake}/bin/cmake";
  libraryNames = [
    "event"
    "event_core"
    "event_extra"
    "event_openssl"
    "event_pthreads"
  ];
in
{
  pname = "libevent";
  inherit
    base
    src
    version
    doxygen
    openssl
    python
    patches
    ;
  inherit (tools) bash coreutils;
  buildFeatures = {
    shared = true;
    static = true;
    openssl = true;
    pthreads = true;
  };
  installedInterface = {
    pkgConfig = true;
    cmake = true;
    rpcGenerator = true;
    apiDocumentation = true;
  };
  tvp.features = final.buildFeatures // final.installedInterface;
  environment = {
    tools = with tools; [
      cmake
      ninja
      patch
      grep
      pkg-config
      final.doxygen
    ];
    libraries = [ final.openssl ];
  };
  runtime = {
    libraries = [ final.openssl ];
    python = final.python;
  };
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "gzip";
    })
    (command "libevent.prepare" ''
      grep -Fx 'AC_INIT(libevent,${final.version}-stable)' configure.ac
      ${lib.concatMapStringsSep "\n" (
        file: "patch --batch --fuzz=0 -p1 < ${file}"
      ) final.patches}
    '')
    (command "libevent.configure" ''
      ${cmakeExe} -S . -B .tvp-build -G Ninja \
        -DCMAKE_MAKE_PROGRAM=${tools.ninja}/bin/ninja \
        -DCMAKE_POLICY_VERSION_MINIMUM=3.5 -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_INSTALL_PREFIX="$out" -DCMAKE_FIND_USE_PACKAGE_REGISTRY=OFF \
        -DCMAKE_FIND_USE_SYSTEM_PACKAGE_REGISTRY=OFF -DCMAKE_DISABLE_FIND_PACKAGE_Git=ON \
        -DOPENSSL_ROOT_DIR=${final.openssl} -DDOXYGEN_EXECUTABLE=${final.doxygen}/bin/doxygen \
        -DEVENT__LIBRARY_TYPE=BOTH -DEVENT__DISABLE_OPENSSL=OFF \
        -DEVENT__DISABLE_THREAD_SUPPORT=OFF -DEVENT__DISABLE_CLOCK_GETTIME=OFF \
        -DEVENT__DISABLE_MM_REPLACEMENT=OFF -DEVENT__DISABLE_DEBUG_MODE=OFF \
        -DEVENT__DOXYGEN=ON -DDOXYGEN_GENERATE_MAN=ON \
        -DEVENT__DISABLE_TESTS=ON -DEVENT__DISABLE_SAMPLES=ON -DEVENT__DISABLE_BENCHMARK=ON
    '')
    (command "libevent.build" ''${cmakeExe} --build .tvp-build --parallel "$NIX_BUILD_CORES"'')
    (command "libevent.install" ''
      ${cmakeExe} --install .tvp-build
      mkdir -p "$out/share/licenses/libevent" "$out/nix-support"
      cp LICENSE "$out/share/licenses/libevent/"
      cp "$TVP_SOURCE_ROOT/source-date-epoch" "$out/nix-support/source-date-epoch"
    '')
    (steps.split "libevent.finalize")
    (outputs.copyArtifacts { })
    (outputs.relocateText {
      paths = [
        "lib/pkgconfig"
        "lib/cmake/libevent"
      ];
    })
    (outputs.shebangs {
      paths = [ "bin/event_rpcgen.py" ];
      names = [ "python" ];
      interpreter = "${final.runtime.python}/bin/python3";
    })
    (outputs.strip { paths = [ "lib" ]; })
    (outputs.stripArchives { paths = [ "lib" ]; })
    (outputs.rpaths {
      paths = [ "lib" ];
      libraries = final.runtime.libraries;
    })
    (outputs.development { libraries = [ final.openssl ]; })
    (outputs.checkSymlinks {
      paths = lib.concatMap (name: [
        "lib/lib${name}.so"
        "lib/lib${name}-2.1.so.7"
      ]) libraryNames;
    })
    (outputs.checkPaths {
      paths = [
        "bin"
        "lib"
      ];
    })
  ];
  meta = {
    description = "Event notification library with asynchronous I/O";
    homepage = "https://libevent.org/";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
  };
}
