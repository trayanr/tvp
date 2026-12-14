# LLVM 3.0 core owns its original configure/Make/install procedure. The catalogue
# release is normalized to 3.0.0; upstream programs and interfaces report 3.0.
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
  doxygen,
  graphviz ? null,
  groff ? null,
  ocaml ? null,
  udis86 ? null,
  oprofile ? null,
  assertions ? true,
  expensiveChecks ? true,
  profiling ? false,
  debugSymbols ? true,
  cxxStandard ? "gnu++98",
  sourcePatches ? [
    ./patches/3.0.0/0001-complete-doc-prerequisites.patch
    ./patches/3.0.0/0002-cxx98-build-interface.patch
    ./patches/3.0.0/0003-dependent-template-accessors.patch
    ./patches/3.0.0/0004-cfg-iterator-debug-range.patch
    ./patches/3.0.0/0005-plugin-object-path-lifetime.patch
  ],
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  # This procedure owns sibling source/ and build/ directories under the
  # prepared root; the generic command helper otherwise enters source/.
  command = steps.command { environment = final.environment; cwd = "."; };
  enabled = value: if value then "yes" else "no";
  makeOptions = [
    "REQUIRES_EH=1"
    "REQUIRES_RTTI=1"
    "ENABLE_PS_DOCS=${if final.groff == null then "0" else "1"}"
  ];
  make = ''${tools.gnumake}/bin/make -C build -j"$NIX_BUILD_CORES" SHELL=${tools.bash}/bin/bash ${lib.escapeShellArgs makeOptions}'';
  configureFlags = [
    "--enable-optimized=yes"
    "--enable-assertions=${enabled final.assertions}"
    "--enable-expensive-checks=${enabled final.expensiveChecks}"
    "--enable-profiling=${enabled final.profiling}"
    "--enable-debug-symbols=${enabled final.debugSymbols}"
    "--enable-debug-runtime=yes"
    "--enable-jit=yes"
    "--enable-threads=yes"
    "--enable-pthreads=yes"
    "--enable-pic=yes"
    "--enable-shared=yes"
    "--enable-libffi=yes"
    "--enable-targets=all"
    "--enable-bindings=${if final.ocaml == null then "none" else "ocaml"}"
    "--enable-docs=yes"
    "--enable-doxygen=yes"
    "--enable-timestamps=no"
    "--with-binutils-include=${final.binutils}/include"
  ]
  ++ lib.optional (final.udis86 != null) "--with-udis86=${final.udis86}/lib"
  ++ lib.optional (final.oprofile != null) "--with-oprofile=${final.oprofile}";
in
{
  pname = "llvm";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base src version python perl libffi gccRuntime binutils doxygen
    graphviz groff ocaml udis86 oprofile assertions expensiveChecks profiling
    debugSymbols cxxStandard sourcePatches
    ;
  inherit (tools) bash coreutils;
  # These operation-only validators are shared with the existing LLVM SDK;
  # no versioned recipe, provider selection or phase dispatch is inherited.
  finalizer = ./native/finalize.py;
  rubyFinalizer = ../../runtimes/ruby/owned/finalize.py;
  archiveFinalizer = ../../libraries/libxml2/ordinary/finalize.py;
  archiveElfFinalizer = ../../libraries/libxml2/ordinary/elf.py;
  elfFinalizer = ../../runtimes/perl/ordinary/elf-finalize.py;
  sourceLayout = {
    sourceBundle = "llvm-3.0.src";
    executableDirectory = "bin";
    includeDirectory = "include";
    libraryDirectory = "lib";
    authoredSourceDirectory = "share/llvm/source";
  };
  installedInterface = {
    upstreamVersion = "3.0";
    sharedLibrary = "libLLVM-3.0.so";
    targetNames = [
      "Alpha" "ARM" "Blackfin" "CBackend" "CellSPU" "CppBackend"
      "Mips" "MBlaze" "MSP430" "PowerPC" "PTX" "Sparc" "SystemZ"
      "X86" "XCore"
    ];
    libffi = true;
    staticLibraries = true;
    ltoLibrary = "libLTO.so";
    goldPlugin = "LLVMgold.so";
    llvmConfig = "bin/llvm-config";
    llvmConfigDialect = "3.0 Perl component flags; no modern --system-libs or --link-shared option";
    orcV1 = null;
    cmakePackageExports = false;
  };
  buildFeatures = {
    upstreamVersion = final.installedInterface.upstreamVersion;
    originalAutoconfMake = true;
    inherit (final) assertions expensiveChecks profiling debugSymbols;
    allTargets = true;
    threads = true;
    pthreads = true;
    pic = true;
    sharedLibraries = true;
    staticLibraries = true;
    exceptions = true;
    rtti = true;
    interpreter = true;
    nativeJit = true;
    ffi = true;
    lto = true;
    goldPlugin = true;
    nativeDisassembler = true;
    runtimeProfilingLibrary = true;
    utilities = true;
    authoredSources = true;
    htmlManuals = true;
    manpages = true;
    doxygenHtml = true;
    doxygenGraphs = final.graphviz != null;
    postscriptManuals = final.groff != null;
    ocamlBindings = final.ocaml != null;
    externalX86Disassembler = final.udis86 != null;
    oprofileJitSymbols = final.oprofile != null;
    missingIntegrations =
      lib.optional (final.ocaml == null) "#588: native OCaml compiler, dependencies and ocamldoc for the authored bindings"
      ++ lib.optional (final.groff == null) "#589: Groff for PostScript command manuals; HTML and man pages remain enabled"
      ++ lib.optional (final.graphviz == null) "#590: ordinary Graphviz for Doxygen DOT graphs and declared graph-viewer interfaces"
      ++ lib.optional (final.udis86 == null) "#591: compatible udis86 external x86 disassembler provider"
      ++ lib.optional (final.oprofile == null) "#592: OProfile libopagent provider for JIT symbol registration"
      ++ [
        "LLVM #305: installed CMake package exports need the actual library dependency graph; the Autoconf procedure does not install them"
        "LLVM #305: Polly is a separate source project, absent from this core archive"
        "Clang and LLDB are separate source projects, absent from this LLVM core archive; this release supplies no LLD project"
      ];
  };
  environment = {
    tools = [
      tools.gnumake tools.grep tools.sed tools.findutils tools.diffutils
      tools.patch tools.python final.python final.perl final.doxygen
      tools.gnutar tools.gzip
    ]
    ++ lib.optional (final.graphviz != null) final.graphviz
    ++ lib.optional (final.groff != null) final.groff
    ++ lib.optional (final.ocaml != null) final.ocaml;
    libraries = [ final.libffi ]
      ++ lib.optional (final.udis86 != null) final.udis86
      ++ lib.optional (final.oprofile != null) final.oprofile;
  };
  runtime = {
    libraries = final.environment.libraries ++ [ final.gccRuntime ];
    shell = tools.bash;
    perl = final.perl;
    tools = lib.optional (final.graphviz != null) final.graphviz;
  };
  # A separate, explicitly requested regression run may use this original target.
  # Production compilation and the normal installed smoke checks do not run it.
  upstreamCheck = ''${make} check-all'';
  plan = steps.sequence [
    (steps.unpack { src = final.src; compression = "gzip"; })
    (command "llvm.authored-source" ''
      export LC_ALL=C LANG=C TZ=UTC0
      test -f source/autoconf/configure.ac
      test -f source/tools/llvm-config/llvm-config.in.in
      test -f ${final.binutils}/include/plugin-api.h
      find source -type f -print0 | sort -z | xargs -0 sha256sum > source-inputs.sha256
      for patch in ${lib.escapeShellArgs (map (patch: "${patch}") final.sourcePatches)}; do
        ${tools.patch}/bin/patch --batch --fuzz=0 -d source -p1 < "$patch"
      done
      mkdir build
    '')
    (command "llvm.configure" ''
      export LC_ALL=C LANG=C TZ=UTC0
      export CONFIG_SHELL=${tools.bash}/bin/bash SHELL=${tools.bash}/bin/bash
      export PERL=${final.perl}/bin/perl
      export POD2HTML=${final.perl}/bin/pod2html POD2MAN=${final.perl}/bin/pod2man
      export DOXYGEN=${final.doxygen}/bin/doxygen
      export TAR=${tools.gnutar}/bin/tar GZIPBIN=${tools.gzip}/bin/gzip
      export CXXFLAGS="''${CXXFLAGS:-} -std=${final.cxxStandard}"
      export LDFLAGS="''${LDFLAGS:-} -Wl,-rpath,$out/lib"
      (
        cd build
        ../source/configure --prefix="$out" \
          ${lib.escapeShellArgs configureFlags} \
          ${lib.optionalString (final.ocaml != null) ''--with-ocaml-libdir="$out/lib/ocaml"''}
      )
      # Doxygen's DOT_PATH expects a directory, whereas the old configure
      # substituted the dot executable. Bind the real declared provider.
      ${tools.sed}/bin/sed -i \
        -e 's|^HAVE_DOT[[:space:]]*=.*|HAVE_DOT = ${if final.graphviz == null then "NO" else "YES"}|' \
        -e 's|^DOT_PATH[[:space:]]*=.*|DOT_PATH = ${if final.graphviz == null then "" else "${final.graphviz}/bin"}|' \
        -e 's|^DOT_NUM_THREADS[[:space:]]*=.*|DOT_NUM_THREADS = '"$NIX_BUILD_CORES"'|' \
        build/docs/doxygen.cfg
      test -s build/Makefile.config
    '')
    (command "llvm.build" ''${make} all'')
    (command "llvm.install" ''
      ${make} install
      mode=$(${final.perl}/bin/perl "$out/bin/llvm-config" --build-mode)
      case "$mode" in Release*|Debug*|Unoptimized*) ;; *) exit 1 ;; esac
      # Upstream intentionally leaves these useful native SDK helpers build-only.
      # Its lit harness remains source/build data, not a fabricated installed run.
      for program in FileCheck FileUpdate count fpcmp not llvm-tblgen; do
        install -Dm755 "build/$mode/bin/$program" "$out/bin/$program"
      done
      mkdir -p "$out/share/llvm" "$out/nix-support/build" "$out/share/licenses/llvm"
      cp -r source "$out/${final.sourceLayout.authoredSourceDirectory}"
      cp build/config.log build/Makefile.config "$out/nix-support/build/"
      cp source-inputs.sha256 "$out/nix-support/"
      cp "$TVP_SOURCE_ROOT/source-date-epoch" "$out/nix-support/source-date-epoch"
      cp source/LICENSE.TXT "$out/share/licenses/llvm/LICENSE.TXT"
      cp ${./README-3.0.0.md} "$out/share/llvm/TVP.md"
      test -f "$out/lib/${final.installedInterface.sharedLibrary}"
      test -f "$out/lib/libLLVMCore.a"
      test -f "$out/lib/${final.installedInterface.ltoLibrary}"
      test -f "$out/lib/LLVMgold.so"
    '')
    (steps.split "llvm.finalize")
    (outputs.copyArtifacts { })
    (steps.command {
      cwd = ".";
      environment.tools = [ tools.python tools.binutils tools.patchelf ];
    } "llvm.installed-layout" ''
      # Raw configure evidence stays immutable in the artifact. The final tree
      # contains only operational metadata, not rewritten historical logs.
      rm -rf "$out/nix-support/build"
      ${tools.python}/bin/python3 -B - "$out" <<'PY'
      import os, re, stat, sys
      from pathlib import Path
      root = Path(sys.argv[1])
      planned = []
      def regular(relative):
          path = root / relative
          for parent in path.parents:
              if parent == root:
                  break
              if not stat.S_ISDIR(parent.lstat().st_mode):
                  raise ValueError(('non-directory installed parent', relative))
          info = path.lstat()
          if not stat.S_ISREG(info.st_mode) or info.st_nlink != 1:
              raise ValueError(('expected singly linked installed text', relative))
          text = path.read_text()
          if '\0' in text:
              raise ValueError(('NUL in installed script', relative))
          return path, text, info
      path, text, info = regular('bin/llvm-config')
      if text.splitlines()[0] != '#!${final.perl}/bin/perl':
          raise ValueError('unsupported installed llvm-config interpreter')
      for variable, value in [('LLVM_SRC_ROOT', str(root / 'share/llvm/source')),
                              ('LLVM_OBJ_ROOT', str(root))]:
          text, count = re.subn(r'^my \$' + variable + r'\s*=.*;$',
                               'my $' + variable + ' = q{' + value + '};', text, flags=re.M)
          if count != 1:
              raise ValueError(('changed llvm-config source layout', variable, count))
      # Upstream deliberately leaves SUB_LDFLAGS blank, but SYSTEM_LIBS adds
      # -lffi. Export its declared non-system provider for real SDK consumers.
      text, count = re.subn(r'^my \$LDFLAGS\s*=\s*q\{\};$',
                           'my $LDFLAGS = q{-L${final.libffi}/lib -Wl,-rpath,${final.libffi}/lib};',
                           text, flags=re.M)
      if count != 1:
          raise ValueError(('changed llvm-config linker flag layout', count))
      text = re.sub(r'^#!.*\n', '#!${final.runtime.perl}/bin/perl\n', text, count=1)
      planned.append((path, text, info))
      for path, text, info in planned:
          path.chmod(stat.S_IMODE(info.st_mode) | stat.S_IWUSR)
          path.write_text(text)
          path.chmod(stat.S_IMODE(info.st_mode))
          os.utime(path, ns=(info.st_atime_ns, info.st_mtime_ns))
      PY
      # The original shared-library rule omits libLTO's ELF SONAME, and gold
      # links its full build path. Repair these installed names before RPATH
      # selection; retain the compiled artifact and the strict path audit.
      ${tools.python}/bin/python3 -B ${./native/lto-3.0.0.py} \
        "$out" ${tools.patchelf}/bin/patchelf ${final.perl}/bin/perl
      # Authored cross-target test data includes foreign object-file fixtures.
      # It never contains an installed artifact prefix and is not host ELF.
      # Keep it out of the host-SDK relocation operation, then restore it intact.
      test ! -e llvm-authored-source
      mv "$out/${final.sourceLayout.authoredSourceDirectory}" llvm-authored-source
      trap 'mv llvm-authored-source "$out/${final.sourceLayout.authoredSourceDirectory}"' EXIT
      ${tools.python}/bin/python3 -B ${final.finalizer} ${
        lib.escapeShellArg (builtins.toJSON {
          rubyFinalizer = final.rubyFinalizer;
          archiveFinalizer = final.archiveFinalizer;
          archiveElfFinalizer = final.archiveElfFinalizer;
          readelf = "${tools.binutils}/bin/readelf";
          patchelf = "${tools.patchelf}/bin/patchelf";
          ar = "${tools.binutils}/bin/ar";
        })
      } "$out" "$TVP_ARTIFACT_ROOT" ${final.elfFinalizer}
      mv llvm-authored-source "$out/${final.sourceLayout.authoredSourceDirectory}"
      trap - EXIT
      if ${tools.grep}/bin/grep -a -r -l -F "$TVP_ARTIFACT_ROOT" "$out"; then
        printf '%s\n' 'LLVM output retains an internal artifact prefix.' >&2
        exit 1
      fi
    '')
    ((outputs.strip { paths = [ "bin" "lib" ]; elfKinds = [ "runtime" ]; }) // {
      enabled = !final.debugSymbols;
    })
    ((outputs.stripArchives { paths = [ "lib" ]; }) // {
      enabled = !final.debugSymbols;
    })
    (outputs.rpaths {
      paths = [ "bin" "lib" ];
      base = final.base;
      libraries = final.runtime.libraries;
      elfKinds = [ "runtime" ];
    })
    (outputs.development { libraries = [ final.libffi final.gccRuntime ]; })
    (outputs.checkPaths { paths = [ "bin" "lib" ]; elfKinds = [ "runtime" ]; })
  ];
  meta = {
    description = "LLVM 3.0 core with all original targets, native JIT/interpreter, FFI and shared/static development interfaces";
    homepage = "https://releases.llvm.org/3.0/";
    license = lib.licenses.ncsa;
    platforms = [ "x86_64-linux" ];
    mainProgram = "llc";
  };
}
