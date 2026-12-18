{
  package,
  context,
  lib,
  ...
}:
let
  spec = package.specification;
  tools = spec.base.tools;
  llvm = "${package}/bin";
  cfg = "${llvm}/llvm-config";
  cmakeDirectory = "${package}/${spec.sourceLayout.cmakeDirectory}";
  sharedLibrary = spec.installedInterface.sharedLibrary;
  pure = ''
    set -Ex
    trap 'status=$?; printf "LLVM7.1 smoke failure: %s (status %s)\n" "$BASH_COMMAND" "$status" >&2; exit "$status"' ERR
    export LC_ALL=C LANG=C TZ=UTC0 HOME="$PWD/home" TMPDIR="$PWD/compiler-tmp"
    mkdir -p "$HOME" "$TMPDIR"
    unset LD_LIBRARY_PATH LIBRARY_PATH CPATH C_INCLUDE_PATH CPLUS_INCLUDE_PATH
    bounded() { ${tools.coreutils}/bin/timeout --kill-after=5s 120s "$@"; }
  '';
in
context.mkSuite {
  inherit package;
  tests = {
    interfaces = {
      tools = [
        tools.grep
        tools.diffutils
        tools.cmake
        tools.ninja
        tools.gcc
        tools.binutils
      ];
      script = pure + ''
        test "$(bounded ${cfg} --version)" = '7.1.0'
        test "$(bounded ${cfg} --prefix)" = '${package}'
        test "$(bounded ${cfg} --bindir)" = '${package}/bin'
        test "$(bounded ${cfg} --includedir)" = '${package}/include'
        test "$(bounded ${cfg} --libdir)" = '${package}/lib'
        test "$(bounded ${cfg} --obj-root)" = '${package}'
        test "$(bounded ${cfg} --src-root)" = '${package}/${spec.sourceLayout.authoredSourceDirectory}'
        test "$(bounded ${cfg} --assertion-mode)" = '${if spec.assertions then "ON" else "OFF"}'
        targets="$(bounded ${cfg} --targets-built)"
        for target in ${builtins.concatStringsSep " " spec.installedInterface.targetNames}; do
          case " $targets " in *" $target "*) ;; *) printf 'missing LLVM target: %s\n' "$target" >&2; exit 1 ;; esac
        done
        case " $targets " in *" Nios2 "*) printf 'unfinished LLVM7 Nios2 backend was exposed\n' >&2; exit 1 ;; esac
        for header in llvm/IR/LLVMContext.h llvm/IR/Module.h llvm/ExecutionEngine/MCJIT.h \
          llvm/ExecutionEngine/OrcMCJITReplacement.h llvm-c/Core.h llvm-c/ExecutionEngine.h llvm-c/OrcBindings.h llvm/Config/Targets.def; do
          test -s '${package}/include/'"$header"
        done
        for archive in LLVMCore LLVMAnalysis LLVMExecutionEngine LLVMMCJIT LLVMOrcJIT LLVMInterpreter LLVMSupport LLVMIntelJITEvents; do
          test -s '${package}/lib/lib'"$archive.a"
        done
        for path in 'lib/${sharedLibrary}' lib/libLTO.so lib/LLVMgold.so \
          '${spec.sourceLayout.cmakeDirectory}/LLVMConfig.cmake' share/doc/llvm/doxygen/html/index.html; do
          test -s '${package}/'"$path"
        done
        for program in llvm-as llvm-dis opt llc lli FileCheck llvm-tblgen; do
          bounded '${llvm}/'"$program" --version > version.txt
          ${tools.grep}/bin/grep -F '7.1.0' version.txt >&2
        done
        for macro in LLVM_ENABLE_THREADS LLVM_ENABLE_ZLIB HAVE_FFI_CALL HAVE_TERMINFO LLVM_USE_INTEL_JITEVENTS; do
          ${tools.grep}/bin/grep -E "^#define $macro 1$" '${package}/share/llvm/configured-features.h' >&2
        done
        cxxflags="$(bounded ${cfg} --cxxflags)"
        ${lib.optionalString spec.expensiveChecks ''
          case " $cxxflags " in *" -D_GLIBCXX_DEBUG "*) ;; *) exit 1 ;; esac
          case " $cxxflags " in *" -DEXPENSIVE_CHECKS "*) ;; *) exit 1 ;; esac
        ''}
        # Select the installed export graph and real provider libraries.
        bounded ${tools.cmake}/bin/cmake -S ${./cmake} -B sdk -G Ninja \
          -DCMAKE_MAKE_PROGRAM=${tools.ninja}/bin/ninja \
          -DCMAKE_C_COMPILER="$CC" -DCMAKE_CXX_COMPILER="$CXX" \
          -DCMAKE_EXE_LINKER_FLAGS="-Wl,-rpath,${package}/lib" \
          -DLLVM_DIR='${cmakeDirectory}' >&2
        ${tools.coreutils}/bin/timeout --kill-after=5s 180s ${tools.ninja}/bin/ninja -C sdk -j"$NIX_BUILD_CORES" >&2
        test "$(bounded ./sdk/consumer)" = llvm71-cmake-ok
        # Repeat both exact TableGen actions that exposed the debug-library
        # self-swap. Their complete installed tables must remain identical.
        for entry in 'gen-intrinsic-impl IntrinsicImpl.inc' 'gen-intrinsic-enums IntrinsicEnums.inc'; do
          read -r action table <<< "$entry"
          bounded ${llvm}/llvm-tblgen -"$action" \
            -I '${package}/include/llvm/IR' -I '${package}/include' \
            '${package}/include/llvm/IR/Intrinsics.td' -o "$table"
          ${tools.diffutils}/bin/cmp "$table" '${package}/include/llvm/IR/'"$table"
        done
        # LLVM7's libxml2 integration merges Windows manifests on Linux.
        # Use the release's own inputs and all original FileCheck assertions.
        bounded ${llvm}/llvm-mt /manifest ${./manifest/first.manifest} \
          /manifest ${./manifest/second.manifest} /out:merged.manifest
        bounded ${llvm}/FileCheck ${./manifest/merge.check} --input-file=merged.manifest
        printf '%s\n' llvm71-interfaces-ok
      '';
      expected = "llvm71-interfaces-ok";
    };
    ghc-ir = {
      tools = [
        tools.gcc
        tools.binutils
        tools.grep
      ];
      script = pure + ''
        bounded ${llvm}/llvm-as ${./ghc-ir.ll} -o original.bc
        bounded ${llvm}/llvm-dis original.bc -o roundtrip.ll
        ${tools.grep}/bin/grep -F 'load i32, i32*' roundtrip.ll >&2
        bounded ${llvm}/opt -O2 -verify original.bc -o optimized.bc
        bounded ${llvm}/llc -relocation-model=pic -filetype=obj optimized.bc -o answer.o
        bounded "$CC" answer.o -o native-answer
        for invocation in './native-answer' '${llvm}/lli original.bc' '${llvm}/lli -force-interpreter original.bc'; do
          if bounded ${tools.bash}/bin/bash -c "$invocation"; then status=0; else status=$?; fi
          test "$status" = 42
        done
        # Exact upstream LLVM7.1 source fixture, not a modern opaque-pointer IR
        # substitution. Its FileCheck assertions exercise the GHC register ABI.
        bounded ${llvm}/llc -tailcallopt -mtriple=x86_64-linux-gnu ${./ghc-cc64.ll} -o ghc.s
        bounded ${llvm}/FileCheck ${./ghc-cc64.ll} < ghc.s
        printf '%s\n' llvm71-ghc-ir-ok
      '';
      expected = "llvm71-ghc-ir-ok";
    };
    development = {
      tools = [
        tools.gcc
        tools.binutils
        tools.grep
        tools.sed
        tools.findutils
        tools.patchelf
        spec.go
        spec.python
      ];
      script = pure + ''
        # A standalone assignment preserves a failed llvm-config exit status;
        # read with a here-string otherwise masks it behind its own success.
        config_cxxflags="$(bounded ${cfg} --cxxflags)"
        read -r -a cxxflags <<< "$config_cxxflags"
        config_ldflags="$(bounded ${cfg} --ldflags)"
        read -r -a ldflags <<< "$config_ldflags"
        # Verify the SDK supplies link-only lookup for the final library's
        # actual indirect runtime dependencies, then use its flags unchanged.
        library_rpath="$(bounded ${tools.patchelf}/bin/patchelf --print-rpath '${package}/lib/${sharedLibrary}')"
        test -n "$library_rpath"
        printf '%s\n' "''${ldflags[@]}" | ${tools.grep}/bin/grep -Fx -- "-Wl,-rpath-link,$library_rpath" >&2
        if bounded ${cfg} --link-shared --libs tvp_missing_component > invalid-component.stdout 2> invalid-component.stderr; then
          printf '%s\n' 'llvm-config accepted an unknown component' >&2
          exit 1
        fi
        ${tools.grep}/bin/grep -F 'unknown component name: tvp_missing_component' invalid-component.stderr >&2
        for linkage in static shared; do
          config_systemlibs="$(bounded ${cfg} --link-"$linkage" --system-libs)"
          read -r -a systemlibs <<< "$config_systemlibs"
          config_mode="$(bounded ${cfg} --link-"$linkage" --shared-mode core mcjit orcjit interpreter native inteljitevents)"
          test "$config_mode" = "$linkage"
          if test "$linkage" = shared; then
            config_names="$(bounded ${cfg} --link-shared --libnames core mcjit orcjit interpreter native inteljitevents)"
            test "$config_names" = '${sharedLibrary}'
            config_files="$(bounded ${cfg} --link-shared --libfiles core mcjit orcjit interpreter native inteljitevents)"
            test "$config_files" = '${package}/lib/${sharedLibrary}'
            test -s "$config_files"
          fi
          for engine in mcjit orcjit; do
            config_libraries="$(bounded ${cfg} --link-"$linkage" --libs core "$engine" interpreter native inteljitevents)"
            read -r -a libraries <<< "$config_libraries"
            test "''${#libraries[@]}" -gt 0
            orc=0
            test "$engine" != orcjit || orc=1
            consumer="api-$linkage-$engine"
            bounded "$CXX" "''${cxxflags[@]}" -DTVP_LLVM_ORC="$orc" ${./api.cpp} \
              "''${ldflags[@]}" -Wl,-rpath,'${package}/lib' \
              "''${libraries[@]}" "''${systemlibs[@]}" -o "$consumer" >&2
            test "$(bounded ./"$consumer")" = llvm71-execution-ok
            if test "$linkage" = shared; then
              bounded ${tools.binutils}/bin/readelf -d "$consumer" > shared-needed.txt
              ${tools.grep}/bin/grep -F '${sharedLibrary}' shared-needed.txt >&2
            fi
          done
        done
        # Execute the original installed EH example, including caught, escaped
        # and foreign C++ exceptions. Isolate runtime text from its IR dump.
        if ! bounded ${package}/examples/ExceptionDemo 2 3 7 -1 > exception.stdout 2> exception.stderr; then
          cat exception.stderr >&2
          exit 1
        fi
        test ! -s exception.stdout
        ${tools.sed}/bin/sed -n '/^Begin Test:$/,/^End Test:$/p' exception.stderr > exception.trace
        cat exception.trace >&2
        for line in \
          'Gen: Executing catch block typeInfo2 in innerCatchFunct' \
          'Gen: Executing catch block typeInfo3 in outerCatchFunct' \
          'runExceptionThrow(...):In C++ catch all.' \
          'runExceptionThrow(...):In C++ catch OurCppRunException with reason: thrown by throwCppException(...).' \
          'End Test:'; do
          test "$(${tools.grep}/bin/grep -Fxc "$line" exception.trace)" = 1
        done
        for function in innerCatchFunct outerCatchFunct; do
          test "$(${tools.grep}/bin/grep -Fxc "Gen: Executing finally block finally in $function" exception.trace)" = 4
        done
        test "$(${tools.grep}/bin/grep -Fxc 'Gen: Foreign exception received.' exception.trace)" = 2
        # Exercise the installed GNU linker plugin through real bitcode input.
        # llvm-as accepts layout-free IR, but LLVM7's LTO InputFile requires
        # the source target's layout before the Gold plugin can consume it.
        cat > lto.ll <<'EOF'
        target datalayout = "e-m:e-i64:64-f80:128-n8:16:32:64-S128"
        target triple = "x86_64-unknown-linux-gnu"
        define i32 @llvm71_lto_answer() { ret i32 42 }
        EOF
        bounded ${llvm}/llvm-as lto.ll -o lto.bc
        bounded ${spec.binutils}/bin/ld --plugin ${package}/lib/LLVMgold.so -r lto.bc -o lto.o
        test -s lto.o
        leftovers=$(${tools.findutils}/bin/find . -maxdepth 1 -name 'lto-llvm.o*' -print)
        test -z "$leftovers"
        cat > main.c <<'EOF'
        #include <stdio.h>
        extern int llvm71_lto_answer(void);
        int main(void) { int value = llvm71_lto_answer(); printf("%d\n", value); return value != 42; }
        EOF
        bounded "$CC" main.c lto.o -o lto-answer
        test "$(bounded ./lto-answer)" = 42
        # Consume the authored ctypes modules through their installed layout,
        # with no host LLVM lookup or writes into the immutable Python package.
        export PYTHONPATH='${package}/${spec.sourceLayout.pythonPackageDirectory}' PYTHONDONTWRITEBYTECODE=1
        test "$(bounded ${spec.python}/bin/python2.7 ${./python.py} "$PWD/lto.bc")" = llvm71-python-ok
        # Use the authored byollvm binding mode against this installed SDK;
        # no go get/module fetch or full upstream binding suite is invoked.
        test -s '${package}/${spec.sourceLayout.goPackageDirectory}/ir.go'
        bounded ${llvm}/llvm-go print-components > go-components.txt
        ${tools.grep}/bin/grep -F asmparser go-components.txt >&2
        bounded ${llvm}/llvm-go print-config > go-config.txt
        ${tools.grep}/bin/grep -F '${package}/include' go-config.txt >&2
        ${tools.grep}/bin/grep -F '${package}/lib' go-config.txt >&2
        export GOPATH='${package}/share/gocode'
        export GOCACHE="$PWD/go-cache" GO111MODULE=off GOPROXY=off GOSUMDB=off CGO_ENABLED=1
        CGO_CPPFLAGS="$(bounded ${cfg} --cppflags)"
        CGO_CXXFLAGS="$(bounded ${cfg} --cxxflags)"
        CGO_LDFLAGS="$(bounded ${cfg} --link-shared --ldflags --libs --system-libs all) -Wl,-rpath,${package}/lib"
        export CGO_CPPFLAGS CGO_CXXFLAGS CGO_LDFLAGS
        actual=$(${tools.coreutils}/bin/timeout --kill-after=5s 300s ${spec.go}/bin/go run -tags=byollvm ${./go.go})
        test "$actual" = llvm71-go-ok
        printf '%s\n' llvm71-development-ok
      '';
      expected = "llvm71-development-ok";
    };
  };
}
