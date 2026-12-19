{ package, context, lib, ... }:
let
  spec = package.specification;
  tools = spec.base.tools;
  llvm = "${package}/bin";
  cfg = "${llvm}/llvm-config";
  pure = ''
    set -Ex
    trap 'status=$?; printf "LLVM3.7 smoke failure: %s (status %s)\n" "$BASH_COMMAND" "$status" >&2; exit "$status"' ERR
    export LC_ALL=C LANG=C TZ=UTC0
    unset LD_LIBRARY_PATH LIBRARY_PATH CPATH C_INCLUDE_PATH CPLUS_INCLUDE_PATH
  '';
in
context.mkSuite {
  inherit package;
  tests = {
    interfaces = {
      tools = [ tools.grep tools.cmake tools.ninja tools.gcc tools.binutils ];
      script = pure + ''
        test "$(${cfg} --version)" = '3.7.1'
        test "$(${cfg} --prefix)" = '${package}'
        test "$(${cfg} --bindir)" = '${package}/bin'
        test "$(${cfg} --includedir)" = '${package}/include'
        test "$(${cfg} --libdir)" = '${package}/lib'
        test "$(${cfg} --obj-root)" = '${package}'
        test "$(${cfg} --src-root)" = '${package}/share/llvm/source'
        test "$(${cfg} --assertion-mode)" = '${if spec.assertions then "ON" else "OFF"}'
        targets="$(${cfg} --targets-built)"
        for target in ${builtins.concatStringsSep " " spec.installedInterface.targetNames}; do
          case " $targets " in *" $target "*) ;; *) printf 'missing LLVM target: %s\n' "$target" >&2; exit 1 ;; esac
        done
        for header in llvm/IR/LLVMContext.h llvm/IR/Module.h llvm/ExecutionEngine/MCJIT.h llvm/ExecutionEngine/OrcMCJITReplacement.h llvm-c/Core.h llvm-c/ExecutionEngine.h llvm/Config/Targets.def; do
          test -s '${package}/include/'"$header"
        done
        for archive in LLVMCore LLVMAnalysis LLVMExecutionEngine LLVMMCJIT LLVMOrcJIT LLVMInterpreter LLVMSupport LLVMIntelJITEvents; do
          test -s '${package}/lib/lib'"$archive.a"
        done
        for path in lib/libLLVM.so.3.7.1 lib/libLTO.so lib/LLVMgold.so share/llvm/cmake/LLVMConfig.cmake share/doc/llvm/doxygen/html/index.html; do
          test -s '${package}/'"$path"
        done
        for program in llvm-as llvm-dis opt llc lli FileCheck llvm-tblgen; do
          ${tools.coreutils}/bin/timeout 30 '${llvm}/'"$program" --version > version.txt
          ${tools.grep}/bin/grep -F '3.7.1' version.txt >&2
        done
        for macro in LLVM_ENABLE_THREADS LLVM_ENABLE_ZLIB HAVE_FFI_CALL HAVE_TERMINFO LLVM_USE_INTEL_JITEVENTS; do
          ${tools.grep}/bin/grep -E "^#define $macro 1$" '${package}/share/llvm/configured-features.h' >&2
        done
        cxxflags=$(${cfg} --cxxflags)
        ${lib.optionalString spec.expensiveChecks ''
          case " $cxxflags " in *" -D_GLIBCXX_DEBUG "*) ;; *) exit 1 ;; esac
          case " $cxxflags " in *" -DXDEBUG "*) ;; *) exit 1 ;; esac
        ''}
        # Consume the actual installed export graph, not a stand-in config.
        ${tools.coreutils}/bin/timeout 120 ${tools.cmake}/bin/cmake -S ${./cmake} -B sdk -G Ninja \
          -DCMAKE_MAKE_PROGRAM=${tools.ninja}/bin/ninja \
          -DCMAKE_C_COMPILER="$CC" -DCMAKE_CXX_COMPILER="$CXX" \
          -DCMAKE_EXE_LINKER_FLAGS="-Wl,-rpath,${package}/lib" \
          -DLLVM_DIR='${package}/share/llvm/cmake' >&2
        ${tools.coreutils}/bin/timeout 180 ${tools.ninja}/bin/ninja -C sdk -j"$NIX_BUILD_CORES" >&2
        actual=$(${tools.coreutils}/bin/timeout 30 ./sdk/consumer)
        test "$actual" = llvm37-cmake-ok
        printf '%s\n' llvm37-interfaces-ok
      '';
      expected = "llvm37-interfaces-ok";
    };
    ghc-ir = {
      tools = [ tools.gcc tools.binutils tools.grep ];
      script = pure + ''
        ${tools.coreutils}/bin/timeout 120 ${llvm}/llvm-as ${./ghc-ir.ll} -o original.bc
        ${tools.coreutils}/bin/timeout 120 ${llvm}/llvm-dis original.bc -o roundtrip.ll
        ${tools.grep}/bin/grep -F 'load i32, i32*' roundtrip.ll >&2
        ${tools.coreutils}/bin/timeout 120 ${llvm}/opt -O2 -verify original.bc -o optimized.bc
        ${tools.coreutils}/bin/timeout 120 ${llvm}/llc -relocation-model=pic -filetype=obj optimized.bc -o answer.o
        "$CC" answer.o -o native-answer
        for invocation in './native-answer' '${llvm}/lli original.bc' '${llvm}/lli -force-interpreter original.bc'; do
          if ${tools.coreutils}/bin/timeout 120 ${tools.bash}/bin/bash -c "$invocation"; then
            status=0
          else
            status=$?
          fi
          test "$status" = 42
        done
        ${tools.coreutils}/bin/timeout 120 ${llvm}/llc -tailcallopt -mtriple=x86_64-linux-gnu ${./ghc-cc64.ll} -o ghc.s
        ${tools.coreutils}/bin/timeout 120 ${llvm}/FileCheck ${./ghc-cc64.ll} < ghc.s
        printf '%s\n' llvm37-ghc-ir-ok
      '';
      expected = "llvm37-ghc-ir-ok";
    };
    development = {
      tools = [ tools.gcc tools.binutils tools.grep tools.findutils spec.go ];
      script = pure + ''
        read -r -a cxxflags <<< "$(${cfg} --cxxflags)"
        read -r -a ldflags <<< "$(${cfg} --ldflags)"
        read -r -a systemlibs <<< "$(${cfg} --system-libs)"
        for engine in mcjit orcjit; do
          read -r -a libraries <<< "$(${cfg} --libs core "$engine" interpreter native inteljitevents)"
          orc=0
          test "$engine" != orcjit || orc=1
          "$CXX" "''${cxxflags[@]}" -DTVP_LLVM_ORC="$orc" ${./api.cpp} \
            "''${ldflags[@]}" -Wl,-rpath,'${package}/lib' \
            "''${libraries[@]}" "''${systemlibs[@]}" -o "api-$engine"
          actual=$(${tools.coreutils}/bin/timeout 120 "./api-$engine")
          test "$actual" = llvm37-execution-ok
        done
        "$CXX" "''${cxxflags[@]}" -DTVP_LLVM_ORC=1 ${./api.cpp} \
          "''${ldflags[@]}" -Wl,-rpath,'${package}/lib' -lLLVM "''${systemlibs[@]}" -o api-shared
        actual=$(${tools.coreutils}/bin/timeout 120 ./api-shared)
        test "$actual" = llvm37-execution-ok
        ${tools.binutils}/bin/readelf -d api-shared | ${tools.grep}/bin/grep -F 'libLLVM.so.3.7' >&2
        # Real GNU linker plugin: bitcode -> relocatable object -> native program.
        cat > lto.ll <<'EOF'
        define i32 @llvm37_lto_answer() { ret i32 42 }
        EOF
        ${llvm}/llvm-as lto.ll -o lto.bc
        ${tools.coreutils}/bin/timeout 120 ${spec.binutils}/bin/ld --plugin ${package}/lib/LLVMgold.so -r lto.bc -o lto.o
        test -s lto.o
        leftovers=$(${tools.findutils}/bin/find . -maxdepth 1 -name 'lto-llvm.o*' -print)
        test -z "$leftovers"
        cat > main.c <<'EOF'
        #include <stdio.h>
        extern int llvm37_lto_answer(void);
        int main(void) { int value = llvm37_lto_answer(); printf("%d\n", value); return value != 42; }
        EOF
        "$CC" main.c lto.o -o lto-answer
        actual=$(${tools.coreutils}/bin/timeout 120 ./lto-answer)
        test "$actual" = 42
        # Upstream documents this byollvm route for separately installed LLVM.
        # The source bindings are local; no go get or module network is involved.
        export GOPATH='${package}/share/gocode' GOCACHE="$PWD/go-cache"
        export GO111MODULE=off GOPROXY=off GOSUMDB=off CGO_ENABLED=1
        export CGO_CPPFLAGS="$(${cfg} --cppflags)"
        export CGO_CXXFLAGS="$(${cfg} --cxxflags)"
        export CGO_LDFLAGS="$(${cfg} --ldflags --libs --system-libs all) -Wl,-rpath,${package}/lib"
        actual=$(${tools.coreutils}/bin/timeout 300 ${spec.go}/bin/go run -tags=byollvm ${./go.go})
        test "$actual" = llvm37-go-ok
        printf '%s\n' llvm37-development-ok
      '';
      expected = "llvm37-development-ok";
    };
  };
}
