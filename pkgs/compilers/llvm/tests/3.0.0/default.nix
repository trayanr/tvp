{ package, context, ... }:
let
  spec = package.specification;
  tools = spec.base.tools;
  llvm = "${package}/bin";
  cfg = "${llvm}/llvm-config";
  pure = ''
    set -Ex
    trap 'status=$?; printf "LLVM 3.0 smoke failure: %s (status %s; captured output=%q)\n" "$BASH_COMMAND" "$status" "''${actual-}" >&2; exit "$status"' ERR
    export LC_ALL=C LANG=C TZ=UTC0
    export HOME="$PWD/home"
    mkdir -p "$HOME"
    unset LD_LIBRARY_PATH LIBRARY_PATH CPATH C_INCLUDE_PATH CPLUS_INCLUDE_PATH
  '';
in
context.mkSuite {
  inherit package;
  tests = {
    interfaces = {
      tools = [ tools.grep tools.gnutar tools.gzip ];
      script = pure + ''
        test "$(${cfg} --version)" = '${spec.installedInterface.upstreamVersion}'
        test "$(${cfg} --prefix)" = '${package}'
        test "$(${cfg} --bindir)" = '${package}/bin'
        test "$(${cfg} --includedir)" = '${package}/include'
        test "$(${cfg} --libdir)" = '${package}/lib'
        cxxflags=$(${cfg} --cxxflags)
        case " $cxxflags " in *" -std=${spec.cxxStandard} "*) ;; *) exit 1 ;; esac
        cflags=$(${cfg} --cflags)
        case " $cflags " in *" -std=${spec.cxxStandard} "*) exit 1 ;; esac
        ldflags=$(${cfg} --ldflags)
        case " $ldflags " in *" -L${spec.libffi}/lib "*) ;; *) exit 1 ;; esac
        case " $ldflags " in *" -Wl,-rpath,${spec.libffi}/lib "*) ;; *) exit 1 ;; esac
        case "$(${cfg} --host-target)" in x86_64-*-linux-gnu) ;; *) exit 1 ;; esac
        targets="$(${cfg} --targets-built)"
        for target in ${builtins.concatStringsSep " " spec.installedInterface.targetNames}; do
          target=$(printf '%s' "$target" | ${tools.coreutils}/bin/tr '[:upper:]' '[:lower:]')
          case " $targets " in *" $target "*) ;; *) printf 'missing LLVM target: %s\n' "$target" >&2; exit 1 ;; esac
        done
        for header in llvm/LLVMContext.h llvm/Module.h llvm-c/Core.h llvm-c/ExecutionEngine.h llvm/Config/Targets.def; do
          test -s '${package}/include/'"$header"
        done
        for archive in LLVMCore LLVMAnalysis LLVMExecutionEngine LLVMJIT LLVMInterpreter LLVMSupport; do
          test -s '${package}/lib/lib'"$archive.a"
        done
        test -s '${package}/lib/${spec.installedInterface.sharedLibrary}'
        test -s '${package}/lib/LLVMgold.so'
        test -s '${package}/lib/libLTO.so'
        for program in llvm-as llvm-dis opt llc lli; do
          # LLVM 3.0's original VersionPrinter deliberately exits 1.
          if ${tools.coreutils}/bin/timeout 30 '${llvm}/'"$program" --version > version.txt; then
            status=0
          else
            status=$?
          fi
          test "$status" = 1
          ${tools.grep}/bin/grep -F 'llvm version 3.0' version.txt >&2
        done
        test -s '${package}/share/man/man1/llvm-config.1'
        test -s '${package}/docs/llvm/html/doxygen/index.html'
        test -s '${package}/docs/llvm/html/doxygen/doxygen.css'
        ${tools.coreutils}/bin/timeout 120 ${tools.gzip}/bin/gzip -dc '${package}/docs/llvm/html.tar.gz' | ${tools.coreutils}/bin/timeout 120 ${tools.gnutar}/bin/tar -tf - > html-members.txt
        ${tools.grep}/bin/grep -Fx 'GettingStarted.html' html-members.txt >&2
        ${tools.coreutils}/bin/timeout 120 ${tools.gzip}/bin/gzip -dc '${package}/docs/llvm/doxygen.tar.gz' | ${tools.coreutils}/bin/timeout 120 ${tools.gnutar}/bin/tar -tf - > doxygen-members.txt
        ${tools.grep}/bin/grep -Fx 'doxygen/html/index.html' doxygen-members.txt >&2
        printf '%s\n' llvm30-interfaces-ok
      '';
      expected = "llvm30-interfaces-ok";
    };
    ghc-ir = {
      tools = [ tools.gcc tools.binutils tools.grep ];
      script = pure + ''
        ${tools.coreutils}/bin/timeout 120 ${llvm}/llvm-as ${./old-pointer.ll} -o original.bc
        ${tools.coreutils}/bin/timeout 120 ${llvm}/llvm-dis original.bc -o roundtrip.ll
        ${tools.grep}/bin/grep -E 'load i32\*' roundtrip.ll >&2
        ${tools.coreutils}/bin/timeout 120 ${llvm}/opt -O2 original.bc -o optimized.bc
        ${tools.coreutils}/bin/timeout 120 ${llvm}/llc -relocation-model=pic -filetype=obj optimized.bc -o answer.o
        "$CC" answer.o -o native-answer
        actual=$(${tools.coreutils}/bin/timeout 120 ./native-answer)
        test "$actual" = 42
        actual=$(${tools.coreutils}/bin/timeout 120 ${llvm}/lli original.bc)
        test "$actual" = 42
        # External abs/puts calls require the declared libffi interpreter path.
        actual=$(${tools.coreutils}/bin/timeout 120 ${llvm}/lli -force-interpreter original.bc)
        test "$actual" = 42
        ${tools.coreutils}/bin/timeout 120 ${llvm}/llc -tailcallopt -mtriple=x86_64-linux-gnu ${./ghc-cc64.ll} -o ghc.s
        ${tools.coreutils}/bin/timeout 120 ${llvm}/FileCheck ${./ghc-cc64.ll} < ghc.s
        ${tools.coreutils}/bin/timeout 120 ${llvm}/opt -jump-threading -verify -S ${./jump-threading.ll} -o threaded.ll
        ${tools.coreutils}/bin/timeout 120 ${llvm}/FileCheck ${./jump-threading.ll} < threaded.ll
        ${tools.coreutils}/bin/timeout 120 ${llvm}/opt -analyze -loops ${./loop-nesting.ll} > loops.txt
        ${tools.grep}/bin/grep -E '^            Loop at depth 4 containing: %loopentry\.7<header><latch><exiting>' loops.txt >&2
        printf '%s\n' llvm30-ghc-ir-ok
      '';
      expected = "llvm30-ghc-ir-ok";
    };
    development = {
      tools = [ tools.gcc tools.binutils tools.grep tools.findutils spec.binutils ];
      libraries = [ package ];
      script = pure + ''
        # llvm-config's real component dependency graph selects static archives.
        "$CXX" $(${cfg} --cxxflags) ${./api.cpp} \
          $(${cfg} --libfiles core analysis jit interpreter native) \
          $(${cfg} --ldflags) -o api-static
        actual=$(${tools.coreutils}/bin/timeout 120 ./api-static)
        test "$actual" = llvm30-development-ok
        "$CXX" $(${cfg} --cxxflags) ${./api.cpp} \
          -L${package}/lib -Wl,-rpath,${package}/lib -lLLVM-3.0 \
          $(${cfg} --ldflags) -o api-shared
        actual=$(${tools.coreutils}/bin/timeout 120 ./api-shared)
        test "$actual" = llvm30-development-ok
        ${tools.binutils}/bin/readelf -d api-shared > dynamic.txt
        ${tools.grep}/bin/grep -F '${spec.installedInterface.sharedLibrary}' dynamic.txt >&2
        ${tools.binutils}/bin/readelf -d ${package}/lib/libLTO.so > lto-dynamic.txt
        ${tools.grep}/bin/grep -F '(SONAME)' lto-dynamic.txt | ${tools.grep}/bin/grep -F '[libLTO.so]' >&2
        ${tools.binutils}/bin/readelf -d ${package}/lib/LLVMgold.so > plugin-dynamic.txt
        ${tools.grep}/bin/grep -F '(NEEDED)' plugin-dynamic.txt | ${tools.grep}/bin/grep -F '[libLTO.so]' >&2
        cat > lto-api.c <<'EOF'
        #include <llvm-c/lto.h>
        #include <stdio.h>
        #include <string.h>
        int main(void) {
          const char *version = lto_get_version();
          if (!version || strncmp(version, "llvm version 3.0", 16) != 0) return 1;
          puts("llvm30-lto-api-ok");
          return 0;
        }
        EOF
        "$CC" -I${package}/include lto-api.c ${package}/lib/libLTO.so \
          -Wl,-rpath,${package}/lib -o lto-api
        ${tools.binutils}/bin/readelf -d lto-api > lto-api-dynamic.txt
        ${tools.grep}/bin/grep -F '(NEEDED)' lto-api-dynamic.txt | ${tools.grep}/bin/grep -F '[libLTO.so]' >&2
        actual=$(${tools.coreutils}/bin/timeout 120 ./lto-api)
        test "$actual" = llvm30-lto-api-ok
        cat > lto.ll <<'EOF'
        define i32 @llvm30_lto_answer() { ret i32 42 }
        EOF
        ${llvm}/llvm-as lto.ll -o lto.bc
        leftovers=$(${tools.coreutils}/bin/timeout 30 ${tools.findutils}/bin/find . -maxdepth 1 -name 'lto-llvm.o*' -print)
        test -z "$leftovers"
        ${tools.coreutils}/bin/timeout 120 ${spec.binutils}/bin/ld --plugin ${package}/lib/LLVMgold.so -r lto.bc -o lto.o
        test -s lto.o
        leftovers=$(${tools.coreutils}/bin/timeout 30 ${tools.findutils}/bin/find . -maxdepth 1 -name 'lto-llvm.o*' -print)
        test -z "$leftovers"
        cat > main.c <<'EOF'
        #include <stdio.h>
        extern int llvm30_lto_answer(void);
        int main(void) { int value = llvm30_lto_answer(); printf("%d\n", value); return value != 42; }
        EOF
        "$CC" main.c lto.o -o lto-answer
        actual=$(${tools.coreutils}/bin/timeout 120 ./lto-answer)
        test "$actual" = 42
        printf '%s\n' llvm30-development-ok
      '';
      expected = "llvm30-development-ok";
    };
  };
}
