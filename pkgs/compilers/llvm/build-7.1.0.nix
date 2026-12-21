# LLVM 7 owns its original CMake build, C++11 SDK and MCJIT/ORC interfaces.
# This complete procedure does not import an older or modern LLVM builder.
{
  tvp,
  lib,
  base,
  src,
  version,
  python,
  perl,
  libffi,
  gccRuntime,
  binutils,
  zlib,
  ncurses,
  libxml2,
  doxygen,
  go,
  libedit ? null,
  sphinx ? null,
  graphviz ? null,
  ocaml ? null,
  oprofile ? null,
  qtHelp ? null,
  libpfm ? null,
  assertions ? true,
  expensiveChecks ? true,
  profiling ? false,
  debugSymbols ? true,
  sourcePatches ? [
    ./patches/7.1.0/0001-installed-sdk-providers.patch
    ./patches/7.1.0/0002-cmake-source-policy.patch
    ./patches/7.1.0/0003-native-python-bindings.patch
    ./patches/7.1.0/0004-guard-expensive-check-shuffle.patch
    ./patches/7.1.0/0005-exception-demo-unwind-pointer.patch
    ./patches/7.1.0/0006-exception-demo-typeinfo-gep.patch
  ],
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command {
    environment = final.environment;
    cwd = ".";
  };
  onOff = value: if value then "ON" else "OFF";
  optionalLibraries =
    lib.optional (final.libedit != null) final.libedit
    ++ lib.optional (final.oprofile != null) final.oprofile
    ++ lib.optional (final.libpfm != null) final.libpfm;
  nativeLibraries = [
    final.libffi
    final.zlib
    final.ncurses
    final.libxml2
    final.gccRuntime
  ]
  ++ optionalLibraries;
  sdkLinkFlags = lib.concatMapStringsSep " " (p: "-L${p}/lib -Wl,-rpath,${p}/lib") nativeLibraries;
  exportedDefinitions = lib.concatStringsSep ";" (
    lib.optionals final.expensiveChecks [
      "-D_GLIBCXX_DEBUG"
      "-DEXPENSIVE_CHECKS"
    ]
  );
in
{
  pname = "llvm";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    python
    perl
    libffi
    gccRuntime
    binutils
    zlib
    ncurses
    libxml2
    doxygen
    go
    libedit
    sphinx
    graphviz
    ocaml
    oprofile
    qtHelp
    libpfm
    assertions
    expensiveChecks
    profiling
    debugSymbols
    sourcePatches
    ;
  inherit (tools) bash coreutils;
  # LLVM7 installs a static llvm-go utility alongside dynamic ELF tools.
  finalizer = ./native/finalize-7.1.0.py;
  rubyFinalizer = ../../runtimes/ruby/owned/finalize.py;
  archiveFinalizer = ../../libraries/libxml2/ordinary/finalize.py;
  archiveElfFinalizer = ../../libraries/libxml2/ordinary/elf.py;
  elfFinalizer = ../../runtimes/perl/ordinary/elf-finalize.py;
  sourceLayout = {
    sourceBundle = "llvm-7.1.0.src";
    executableDirectory = "bin";
    includeDirectory = "include";
    libraryDirectory = "lib";
    authoredSourceDirectory = "share/llvm/source";
    cmakeDirectory = "lib/cmake/llvm";
    pythonPackageDirectory = "lib/python2.7/site-packages";
    goPackageDirectory = "share/gocode/src/llvm.org/llvm/bindings/go/llvm";
  };
  installedInterface = {
    upstreamVersion = "7.1.0";
    sharedLibrary = "libLLVM-7.1.so";
    ltoLibrary = "libLTO.so";
    goldPlugin = "LLVMgold.so";
    llvmConfig = "bin/llvm-config";
    llvmConfigDialect = "7.1 native component flags with --link-static/--link-shared and --system-libs";
    targetNames = [
      "AArch64"
      "AMDGPU"
      "ARM"
      "BPF"
      "Hexagon"
      "Lanai"
      "Mips"
      "MSP430"
      "NVPTX"
      "PowerPC"
      "Sparc"
      "SystemZ"
      "X86"
      "XCore"
      "ARC"
      "AVR"
      "RISCV"
      "WebAssembly"
    ];
    cmakePackageExports = true;
    staticLibraries = true;
    orcV1 = true;
    libffi = true;
  };
  buildFeatures = {
    originalCmake = true;
    cxxStandard = "c++11";
    inherit (final)
      assertions
      expensiveChecks
      profiling
      debugSymbols
      ;
    allStandardTargets = true;
    experimentalTargets = [
      "ARC"
      "AVR"
      "RISCV"
      "WebAssembly"
    ];
    excludedTargets.Nios2 = "#305: LLVM7.1 experimental backend has stale pure virtual MC interfaces, no instruction encoder, placeholder relocations/fixups and no-op padding; CI539 and source audit confirm it is not a usable object backend.";

    threads = true;
    pic = true;
    sharedLibraries = true;
    staticLibraries = true;
    exceptions = true;
    rtti = true;
    interpreter = true;
    nativeJit = true;
    mcjit = true;
    orcV1 = true;
    ffi = true;
    zlib = true;
    terminfo = true;
    lineEditor = final.libedit != null;
    lto = true;
    goldPlugin = true;
    nativeDisassembler = true;
    intelJitEvents = true;
    utilities = true;
    authoredSources = true;
    goBindings = true;
    pythonBindings = true;
    perfJitEvents = true;
    xmlManifests = true;
    exegesisPerformanceCounters = final.libpfm != null;
    cmakePackageExports = true;
    doxygenHtml = true;
    doxygenGraphs = final.graphviz != null;
    htmlManuals = final.sphinx != null;
    manpages = final.sphinx != null;
    ocamlBindings = final.ocaml != null;
    oprofileJitSymbols = final.oprofile != null;
    qtCompressedHelp = final.qtHelp != null;
    missingIntegrations =
      lib.optional (
        final.libedit == null
      ) "#605: libedit for the native LineEditor editing/history interface"
      ++ lib.optional (
        final.sphinx == null
      ) "#606: compatible Sphinx for authored reStructuredText HTML and man pages"
      ++ lib.optional (
        final.qtHelp == null
      ) "#607: Qt qhelpgenerator for optional Doxygen compressed-help format"
      ++ lib.optional (
        final.ocaml == null
      ) "#588: OCaml >=4, ocamlfind and ctypes >=0.4 for authored bindings"
      ++ lib.optional (final.graphviz == null) "#590: ordinary Graphviz for Doxygen DOT graphs"
      ++ lib.optional (
        final.oprofile == null
      ) "#592: compatible OProfile libopagent for JIT symbol registration"
      ++ lib.optional (
        final.libpfm == null
      ) "#611: libpfm4 for llvm-exegesis hardware performance measurements"
      ++ [
        "Separate upstream Clang/extra/LLD/compiler-rt/libc++/libc++abi/libunwind/Polly/OpenMP/LLDB project work remains on #305; this prerequisite installs the complete LLVM core SDK."
      ];
  };
  environment = {
    tools = [
      tools.cmake
      tools.ninja
      tools.patch
      tools.grep
      tools.sed
      tools.findutils
      tools.diffutils
      tools.python
      tools.binutils
      tools.patchelf
      final.python
      final.perl
      final.doxygen
      final.go
    ]
    ++ lib.optional (final.sphinx != null) final.sphinx
    ++ lib.optional (final.graphviz != null) final.graphviz
    ++ lib.optional (final.ocaml != null) final.ocaml
    ++ lib.optional (final.qtHelp != null) final.qtHelp;
    libraries = nativeLibraries;
  };
  runtime = {
    libraries = nativeLibraries;
    shell = tools.bash;
    python = final.python;
    perl = final.perl;
    go = final.go;
  };
  cmakeFlags = [
    "-DCMAKE_POLICY_VERSION_MINIMUM=3.5"
    "-DCMAKE_BUILD_TYPE=${if final.debugSymbols then "RelWithDebInfo" else "Release"}"
    "-DLLVM_TARGETS_TO_BUILD=all"
    "-DLLVM_EXPERIMENTAL_TARGETS_TO_BUILD=ARC;AVR;RISCV;WebAssembly"
    "-DBUILD_SHARED_LIBS=OFF"
    "-DLLVM_BUILD_LLVM_DYLIB=ON"
    # LLVM7 llvm-config requires this to select its monolithic shared SDK.
    # Explicit --link-static still selects the complete component archives.
    "-DLLVM_LINK_LLVM_DYLIB=ON"
    # Preserve LLVM7's complete component set in the monolithic core SDK.
    "-DLLVM_DYLIB_COMPONENTS=all"
    "-DLLVM_ENABLE_EH=ON"
    "-DLLVM_ENABLE_RTTI=ON"
    "-DLLVM_ENABLE_THREADS=ON"
    "-DLLVM_ENABLE_PIC=ON"
    "-DLLVM_ENABLE_ASSERTIONS=${onOff final.assertions}"
    "-DLLVM_ENABLE_EXPENSIVE_CHECKS=${onOff final.expensiveChecks}"
    "-DLLVM_ENABLE_BACKTRACES=ON"
    "-DLLVM_ENABLE_CRASH_OVERRIDES=ON"
    "-DLLVM_USE_INTEL_JITEVENTS=ON"
    "-DLLVM_USE_PERF=ON"
    "-DLLVM_ENABLE_LIBXML2=FORCE_ON"
    "-DLIBXML2_INCLUDE_DIR=${final.libxml2}/include/libxml2"
    "-DLIBXML2_LIBRARY=${final.libxml2}/lib/libxml2.so"
    "-DLLVM_ENABLE_LIBEDIT=${onOff (final.libedit != null)}"
    "-DLLVM_ENABLE_LIBPFM=${onOff (final.libpfm != null)}"
    "-DLLVM_USE_OPROFILE=${onOff (final.oprofile != null)}"
    "-DLLVM_ENABLE_FFI=ON"
    "-DFFI_INCLUDE_DIR=${final.libffi}/include"
    "-DFFI_LIBRARY_DIR=${final.libffi}/lib"
    "-DLLVM_ENABLE_ZLIB=ON"
    "-DLLVM_ENABLE_TERMINFO=ON"
    "-DLLVM_BINUTILS_INCDIR=${final.binutils}/include"
    "-DLLVM_INCLUDE_TOOLS=ON"
    "-DLLVM_BUILD_TOOLS=ON"
    "-DLLVM_INCLUDE_UTILS=ON"
    "-DLLVM_INSTALL_UTILS=ON"
    "-DLLVM_BUILD_RUNTIME=ON"
    "-DLLVM_INCLUDE_EXAMPLES=ON"
    "-DLLVM_BUILD_EXAMPLES=ON"
    "-DLLVM_INCLUDE_TESTS=ON"
    "-DLLVM_BUILD_TESTS=OFF"
    "-DLLVM_INSTALL_TOOLCHAIN_ONLY=OFF"
    "-DLLVM_INCLUDE_DOCS=ON"
    "-DLLVM_BUILD_DOCS=ON"
    "-DLLVM_ENABLE_DOXYGEN=ON"
    "-DLLVM_INSTALL_DOXYGEN_HTML_DIR=share/doc/llvm/doxygen/html"
    "-DDOXYGEN_EXECUTABLE=${final.doxygen}/bin/doxygen"
    "-DLLVM_ENABLE_SPHINX=${onOff (final.sphinx != null)}"
    "-DLLVM_ENABLE_DOXYGEN_QT_HELP=${onOff (final.qtHelp != null)}"
    "-DPYTHON_EXECUTABLE=${final.python}/bin/python2.7"
    "-DLLVM_ENABLE_BINDINGS=ON"
    "-DGO_EXECUTABLE=${final.go}/bin/go"
    "-DTVP_LLVM_EXPORTED_DEFINITIONS=${exportedDefinitions}"
    "-DTVP_LLVM_EXPORTED_FLAGS=${
      lib.concatStringsSep " " (
        lib.optionals final.expensiveChecks [
          "-D_GLIBCXX_DEBUG"
          "-DEXPENSIVE_CHECKS"
        ]
      )
    }"
    "-DTVP_LLVM_ZLIB_LIBRARY=${final.zlib}/lib/libz.so"
    "-DTVP_LLVM_TERMINFO_LIBDIR=${final.ncurses}/lib"
    "-DTVP_LLVM_LIBEDIT_LIBRARY=${
      if final.libedit == null then "" else "${final.libedit}/lib/libedit.so"
    }"
    "-DTVP_LLVM_LIBPFM_LIBRARY=${if final.libpfm == null then "" else "${final.libpfm}/lib/libpfm.so"}"
    "-DTVP_LLVM_OPROFILE_LIBRARY=${
      if final.oprofile == null then "" else "${final.oprofile}/lib/libopagent.so"
    }"
  ]
  ++ lib.optionals (final.sphinx != null) [
    "-DSPHINX_EXECUTABLE=${final.sphinx}/bin/sphinx-build"
    "-DSPHINX_OUTPUT_HTML=ON"
    "-DSPHINX_OUTPUT_MAN=ON"
  ]
  ++ lib.optionals (final.qtHelp != null) [
    "-DLLVM_DOXYGEN_QHELPGENERATOR_PATH=${final.qtHelp}/bin/qhelpgenerator"
  ];
  # Kept opt-in: ordinary production never executes LLVM's upstream testsuite.
  upstreamCheck = ''${tools.ninja}/bin/ninja -C build -j"$NIX_BUILD_CORES" check-llvm'';
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "xz";
    })
    (command "llvm.authored-source" ''
      export LC_ALL=C LANG=C TZ=UTC0
      test -f source/CMakeLists.txt
      test -f source/tools/llvm-config/llvm-config.cpp
      test -f ${final.binutils}/include/plugin-api.h
      find source -type f -print0 | sort -z | xargs -0 sha256sum > source-inputs.sha256
      for patch in ${lib.escapeShellArgs (map (p: "${p}") final.sourcePatches)}; do
        ${tools.patch}/bin/patch --batch --fuzz=0 -p1 -d source < "$patch" > patch.log 2>&1 || { cat patch.log >&2; exit 1; }
        cat patch.log >&2
        if ${tools.grep}/bin/grep -E 'fuzz|offset' patch.log; then exit 1; fi
      done
      mkdir build
    '')
    (command "llvm.configure" ''
      export LC_ALL=C LANG=C TZ=UTC0
      export GOPATH="$PWD/go-work" GOCACHE="$PWD/go-cache" GO111MODULE=off GOPROXY=off GOSUMDB=off PYTHONDONTWRITEBYTECODE=1
      export CFLAGS="''${CFLAGS:-} ${lib.optionalString final.profiling "-pg"}"
      export CXXFLAGS="''${CXXFLAGS:-} ${lib.optionalString final.profiling "-pg"}"
      ${tools.cmake}/bin/cmake -S source -B build -G Ninja \
        -DCMAKE_MAKE_PROGRAM=${tools.ninja}/bin/ninja \
        -DCMAKE_INSTALL_PREFIX="$out" -DCMAKE_INSTALL_LIBDIR=lib \
        -DCMAKE_INSTALL_RPATH="$out/lib" \
        -DCMAKE_C_COMPILER="$CC" -DCMAKE_CXX_COMPILER="$CXX" \
        -DCMAKE_EXE_LINKER_FLAGS=${
          lib.escapeShellArg (sdkLinkFlags + lib.optionalString final.profiling " -pg")
        } \
        -DCMAKE_SHARED_LINKER_FLAGS=${
          lib.escapeShellArg (sdkLinkFlags + lib.optionalString final.profiling " -pg")
        } \
        -DCMAKE_CXX_LINK_FLAGS=${lib.escapeShellArg sdkLinkFlags} \
        -DCMAKE_PREFIX_PATH=${lib.escapeShellArg (lib.concatStringsSep ";" (map toString nativeLibraries))} \
        -DCMAKE_FIND_USE_PACKAGE_REGISTRY=OFF -DCMAKE_FIND_USE_SYSTEM_PACKAGE_REGISTRY=OFF \
        ${lib.escapeShellArgs final.cmakeFlags}
      # Doxygen consumes source input and a declared renderer, not prebuilt HTML.
      ${tools.sed}/bin/sed -i \
        -e 's|^HAVE_DOT[[:space:]]*=.*|HAVE_DOT = ${if final.graphviz == null then "NO" else "YES"}|' \
        -e 's|^DOT_PATH[[:space:]]*=.*|DOT_PATH = ${
          if final.graphviz == null then "" else "${final.graphviz}/bin"
        }|' \
        -e 's|^DOT_NUM_THREADS[[:space:]]*=.*|DOT_NUM_THREADS = '"$NIX_BUILD_CORES"'|' build/docs/doxygen.cfg
      test -s build/CMakeCache.txt
      for macro in LLVM_ENABLE_THREADS LLVM_ENABLE_ZLIB HAVE_FFI_CALL HAVE_TERMINFO LLVM_USE_INTEL_JITEVENTS LLVM_LIBXML2_ENABLED LLVM_USE_PERF; do
        ${tools.grep}/bin/grep -E "^#define $macro 1$" build/include/llvm/Config/config.h build/include/llvm/Config/llvm-config.h
      done
    '')
    (command "llvm.build" ''
      # Each production step has its own shell. llvm-go is compiled here,
      # so configure's writable Go paths must be set again for Ninja.
      export GOPATH="$PWD/go-work" GOCACHE="$PWD/go-cache" GO111MODULE=off GOPROXY=off GOSUMDB=off PYTHONDONTWRITEBYTECODE=1
      ${tools.ninja}/bin/ninja -C build -j"$NIX_BUILD_CORES"
    '')
    (command "llvm.install" ''
      # Ninja install may bring llvm-go up to date before copying it.
      export GOPATH="$PWD/go-work" GOCACHE="$PWD/go-cache" GO111MODULE=off GOPROXY=off GOSUMDB=off PYTHONDONTWRITEBYTECODE=1
      ${tools.ninja}/bin/ninja -C build -j"$NIX_BUILD_CORES" install
      # Upstream builds llvm-go but has no installation rule for its helper.
      test -x build/bin/llvm-go
      cp build/bin/llvm-go "$out/bin/llvm-go"
      # LLVM7 installs the HTML directory contents to the declared destination.
      test -s "$out/share/doc/llvm/doxygen/html/index.html"
      mkdir -p "$out/nix-support/build" "$out/share/llvm" "$out/share/licenses/llvm" "$out/${final.sourceLayout.goPackageDirectory}"
      cp build/CMakeCache.txt "$out/nix-support/build/"
      ${tools.grep}/bin/grep -h -E '^#define (LLVM_ENABLE_THREADS|LLVM_ENABLE_ZLIB|HAVE_FFI_CALL|HAVE_TERMINFO|LLVM_USE_INTEL_JITEVENTS|LLVM_USE_PERF|LLVM_LIBXML2_ENABLED|HAVE_LIBEDIT|HAVE_LIBPFM) [01]$' \
        build/include/llvm/Config/config.h build/include/llvm/Config/llvm-config.h > "$out/share/llvm/configured-features.h"
      cp source-inputs.sha256 "$out/nix-support/source-inputs.sha256"
      cp "$TVP_SOURCE_ROOT/source-date-epoch" "$out/nix-support/source-date-epoch"
      cp -r source "$out/${final.sourceLayout.authoredSourceDirectory}"
      cp -r source/bindings/go/llvm/. "$out/${final.sourceLayout.goPackageDirectory}/"
      mkdir -p "$out/${final.sourceLayout.pythonPackageDirectory}"
      cp -r source/bindings/python/llvm "$out/${final.sourceLayout.pythonPackageDirectory}/"
      cp source/LICENSE.TXT "$out/share/licenses/llvm/LICENSE.TXT"
      cp ${./licenses/shuffle-backport-LICENSE.TXT} "$out/share/licenses/llvm/shuffle-backport-LICENSE.TXT"
      cp ${./README-7.1.0.md} "$out/share/llvm/TVP.md"
      for path in lib/libLLVM-7.1.so lib/libLLVMCore.a lib/libLLVMOrcJIT.a lib/libLTO.so lib/LLVMgold.so lib/cmake/llvm/LLVMConfig.cmake; do
        test -s "$out/$path"
      done
      for utility in FileCheck count not llvm-tblgen; do test -x "$out/bin/$utility"; done
    '')
    (steps.split "llvm.finalize")
    (outputs.copyArtifacts { })
    (command "llvm.relocate-installed" ''
      rm -rf "$out/nix-support/build"
      # Foreign object fixtures in authored source are data, not host ELFs.
      mv "$out/${final.sourceLayout.authoredSourceDirectory}" llvm-authored-source
      trap 'mv llvm-authored-source "$out/${final.sourceLayout.authoredSourceDirectory}"' EXIT
      ${tools.python}/bin/python3 -B ${final.finalizer} ${
        lib.escapeShellArg (
          builtins.toJSON {
            rubyFinalizer = final.rubyFinalizer;
            archiveFinalizer = final.archiveFinalizer;
            archiveElfFinalizer = final.archiveElfFinalizer;
            readelf = "${tools.binutils}/bin/readelf";
            patchelf = "${tools.patchelf}/bin/patchelf";
            ar = "${tools.binutils}/bin/ar";
          }
        )
      } "$out" "$TVP_ARTIFACT_ROOT" ${final.elfFinalizer}
      mv llvm-authored-source "$out/${final.sourceLayout.authoredSourceDirectory}"
      trap - EXIT
      if ${tools.grep}/bin/grep -a -r -l -F "$TVP_ARTIFACT_ROOT" "$out"; then exit 1; fi
    '')
    (
      (outputs.strip {
        paths = [
          "bin"
          "lib"
        ];
        elfKinds = [ "runtime" ];
      })
      // {
        enabled = !final.debugSymbols;
      }
    )
    ((outputs.stripArchives { paths = [ "lib" ]; }) // { enabled = !final.debugSymbols; })
    (outputs.rpaths {
      paths = [
        "bin"
        "lib"
      ];
      base = final.base;
      libraries = nativeLibraries;
      elfKinds = [ "runtime" ];
    })
    (command "llvm.sdk-link-flags" ''
      # The selected GNU linker needs explicit link-time lookup for libLLVM's
      # indirect DSOs under its libc sysroot. Match the installed LLVM11 SDK
      # repair, deriving paths from this finalized library rather than the host.
      link_paths=$(${tools.patchelf}/bin/patchelf --print-rpath "$out/lib/${final.installedInterface.sharedLibrary}")
      test -n "$link_paths"
      IFS=: read -r -a directories <<< "$link_paths"
      for directory in "''${directories[@]}"; do
        [[ "$directory" == /nix/store/* && -d "$directory" ]]
      done
      config="$out/bin/llvm-config"
      unwrapped="$out/bin/.llvm-config-unwrapped"
      test -f "$config"
      test ! -L "$config"
      test ! -e "$unwrapped"
      test ! -L "$unwrapped"
      config_ldflags="$("$config" --ldflags)"
      [[ "$config_ldflags" == "-L$out/lib "* ]]
      mv -- "$config" "$unwrapped"
      {
        printf '#!%s\n' ${lib.escapeShellArg "${tools.bash}/bin/bash"}
        printf 'llvm_config=%q\n' "$unwrapped"
        printf 'llvm_libdir=%q\n' "$out/lib"
        printf 'llvm_link_flag=%q\n' "-Wl,-rpath-link,$link_paths"
        cat ${./native/llvm-config-link-flags.sh}
      } > "$config"
      chmod +x "$config"
    '')
    (outputs.development { libraries = nativeLibraries; })
    (outputs.checkPaths {
      paths = [
        "bin"
        "lib"
      ];
      elfKinds = [ "runtime" ];
    })
  ];
  meta = {
    description = "LLVM7 core with complete native CMake SDK, all fourteen standard targets and four compatible experiments, MCJIT/ORC, Python/Go bindings, XML/FFI and static/shared interfaces";
    homepage = "https://releases.llvm.org/7.1.0/";
    license = [
      lib.licenses.ncsa
      lib.licenses.asl20-llvm
    ];
    platforms = [ "x86_64-linux" ];
    mainProgram = "llc";
  };
}
