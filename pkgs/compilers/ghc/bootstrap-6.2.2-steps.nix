# Shared source order and native construction for the two GHC 6.2.2 stages.
{
  tools,
  compiler,
  cc,
  h98Top,
  rtsHeaders,
  baseHeaders,
  cflags,
  targetBase,
  haskell98,
  rts,
  gmp,
}:
{
  sourceOrder = ''
    # The original no-GHCi/no-NCG compiler directories. Keep complete source
    # inventory and original authored SOURCE boot interfaces in these dirs.
    printf '%s\n' utils basicTypes types hsSyn prelude rename typecheck deSugar coreSyn \
      specialise simplCore stranal stgSyn simplStg codeGen absCSyn main \
      profiling parser cprAnalysis compMan ndpFlatten > compiler-directories.txt
    : > source-modules.tsv
    while IFS= read -r directory; do
      for source in ghc/compiler/"$directory"/*.hs ghc/compiler/"$directory"/*.lhs; do
        test -f "$source" || continue
        name=''${source##*/}; name=''${name%.hs}; name=''${name%.lhs}
        case "$name" in HsGeneric|DsMeta|TcSplice|Convert) continue ;; esac
        printf '%s\t%s\n' "$name" "''${source#ghc/compiler/}" >> source-modules.tsv
      done
    done < compiler-directories.txt
    test "$(wc -l < source-modules.tsv)" = 220
    cut -f1 source-modules.tsv | sort > source-module-names.txt
    test "$(sort -u source-module-names.txt | wc -l)" = 220
    # The pinned broad order has235 names. Native source selection removes
    # bytecode/GHCi modules; Config is generated, and HsVersions.h adds the
    # otherwise-hidden Constants -> FastString dependency.
    test "$(wc -l < bootstrap-reference/build/order-6.2.2.txt)" = 235
    printf '%s\n' Config PrimPacked FastString Constants > module-order.names
    while IFS= read -r name; do
      case "$name" in Config|PrimPacked|FastString|Constants) continue ;; esac
      if ${tools.grep}/bin/grep -Fxq "$name" source-module-names.txt; then
        printf '%s\n' "$name" >> module-order.names
      fi
    done < bootstrap-reference/build/order-6.2.2.txt
    test "$(wc -l < module-order.names)" = 220
    sort module-order.names > ordered-module-names.txt
    ${tools.diffutils}/bin/cmp source-module-names.txt ordered-module-names.txt
    : > module-order.tsv
    while IFS= read -r name; do
      ${tools.grep}/bin/grep -E "^$name"$'\t' source-modules.tsv >> module-order.tsv
    done < module-order.names
  '';

  compileModules = ''
    mkdir compiler-logs compiler-tmp
    cat > compile-module.sh <<'EOF'
    set -euo pipefail
    module=$1
    source=$2
    module_started=$SECONDS
    top=${h98Top}
    stem=''${source%.*}
    export TMPDIR="$PWD/../../compiler-tmp/$module"
    mkdir -p "$TMPDIR"
    log="../../compiler-logs/$module.log"
    idirs=()
    while IFS= read -r directory; do idirs+=("-i$directory"); done < ../../compiler-directories.txt
    opt=-O
    extra=()
    case "$source" in
      parser/Parser.hs) opt=-Onot; extra+=(-fno-warn-incomplete-patterns -fvia-C) ;;
      main/ParsePkgConf.hs) extra+=(-fno-warn-incomplete-patterns) ;;
      utils/Binary.hs) extra+=(-funbox-strict-fields) ;;
      parser/Lexer.hs) extra+=(-funbox-strict-fields) ;;
      prelude/PrimOp.lhs) extra+=(-no-recomp) ;;
      prelude/PrelRules.lhs|utils/Panic.lhs) extra+=(-fvia-C) ;;
      compMan/CompManager.lhs|main/CmdLineOpts.lhs|main/DriverFlags.hs|main/DriverMkDepend.hs|main/DriverPipeline.hs|main/DriverState.hs|main/DriverUtil.hs|main/Finder.lhs|main/SysTools.lhs) extra+=(-fno-cse) ;;
    esac
    if ! ${compiler} +RTS -K50M -RTS -B"$top" -v1 -C -cpp -fglasgow-exts \
      -I. -IcodeGen -InativeGen -Iparser -DOMIT_NATIVE_CODEGEN \
      '-#include' '"hschooks.h"' -recomp "''${idirs[@]}" "$opt" "''${extra[@]}" \
      -o "$stem.hc" -ohi "$stem.hi" "$source" > "$log" 2>&1; then
      cat "$log" >&2
      exit 1
    fi
    test -s "$stem.hi"
    test -s "$stem.hc"
    if ! ${compiler} +RTS -K50M -RTS -B"$top" --show-iface "$stem.hi" >> "$log" 2>&1; then
      cat "$log" >&2
      exit 1
    fi
    printf 'native GHC %s: interface and emitted C produced (%ss elapsed)\n' \
      "$module" "$((SECONDS - module_started))"
    EOF
    (
      cd ghc/compiler
      idirs=()
      while IFS= read -r directory; do idirs+=("-i$directory"); done < ../../compiler-directories.txt
      sources=()
      printf 'SHELL := %s\n.DELETE_ON_ERROR:\n.PHONY: all\nall:' '${tools.bash}/bin/bash' > ../../compiler-modules.mk
      while IFS=$'\t' read -r module source; do
        sources+=("$source")
        stem=''${source%.*}
        printf ' %s.hi' "$stem" >> ../../compiler-modules.mk
      done < ../../module-order.tsv
      printf '\n\n' >> ../../compiler-modules.mk
      while IFS=$'\t' read -r module source; do
        # Make releases the interface prerequisite only after compilation
        # and --show-iface have both succeeded, not when the file appears.
        printf '%s.hi: %s\n\t%s ../../compile-module.sh %s %s\n\n' \
          "''${source%.*}" "$source" '${tools.bash}/bin/bash' "$module" "$source" >> ../../compiler-modules.mk
      done < ../../module-order.tsv
      # Use the original driver's CPP-aware imports and SOURCE boot rules;
      # -osuf hi makes its dependency targets the interfaces Make builds.
      export TMPDIR="$PWD/../../compiler-tmp/dependencies"
      mkdir -p "$TMPDIR"
      ${compiler} +RTS -K50M -RTS -B${h98Top} -M -osuf hi -cpp -fglasgow-exts \
        -I. -IcodeGen -InativeGen -Iparser -DOMIT_NATIVE_CODEGEN "''${idirs[@]}" \
        -optdep-f -optdep../../compiler-modules.mk "''${sources[@]}"
      ${tools.gnumake}/bin/make -rR -f ../../compiler-modules.mk -j"$NIX_BUILD_CORES" all
    )
  '';

  nativeCompiler = ''
    mkdir compiler-objects
    printf 'all: ghc-native\n\n' > native-build.mk
    : > compiler-objects.list
    while IFS=$'\t' read -r module source; do
      hc="ghc/compiler/''${source%.*}.hc"
      object="compiler-objects/$module.o"
      printf '%s\n' "$object" >> compiler-objects.list
      printf '%s: %s\n\t%s %s -I%s -Ighc/compiler/parser -Ighc/compiler -I%s -include %s/Stg.h -c -x c $< -o $@\n\n' \
        "$object" "$hc" '${cc}' '${cflags}' \
        '${rtsHeaders}' '${baseHeaders}' '${rtsHeaders}' >> native-build.mk
    done < module-order.tsv
    for pair in hschooks:parser/hschooks.c rawSystem:cbits/rawSystem.c; do
      object="compiler-objects/c_''${pair%%:*}.o"
      printf '%s\n' "$object" >> compiler-objects.list
      printf '%s: ghc/compiler/%s\n\t%s %s -I%s -Ighc/compiler/parser -Ighc/compiler -I%s -c $< -o $@\n\n' \
        "$object" "''${pair#*:}" '${cc}' '${cflags}' \
        '${rtsHeaders}' '${baseHeaders}' >> native-build.mk
    done
    printf 'ghc-native:' >> native-build.mk
    while IFS= read -r object; do printf ' %s' "$object" >> native-build.mk; done < compiler-objects.list
    printf '\n\t%s -no-pie -o $@ $^' '${cc}' >> native-build.mk
    while IFS= read -r root; do printf ' %s' "$root" >> native-build.mk; done < ${targetBase}/${targetBase.specification.sourceLayout.linkOptions}
    printf ' -Wl,--start-group %s %s %s %s -Wl,--end-group -L%s/lib -Wl,-rpath,%s/lib -lgmp -lm -ldl\n' \
      '${haskell98}/${haskell98.specification.sourceLayout.archive}' \
      '${targetBase}/${targetBase.specification.sourceLayout.archive}' \
      '${targetBase}/${targetBase.specification.sourceLayout.cbitsArchive}' \
      '${rts}/${rts.specification.sourceLayout.archive}' '${gmp}' '${gmp}' >> native-build.mk
    ${tools.gnumake}/bin/make -f native-build.mk -j"$NIX_BUILD_CORES" all
    test "$(wc -l < compiler-objects.list)" = 222
    test -s ghc-native
  '';
}
