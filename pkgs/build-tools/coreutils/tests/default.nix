{
  package,
  lib,
  context,
}:
let
  locale = context.fixtures.gnuLocale;
  features = package.specification.buildFeatures or { };
  singleBinary = features.singleBinary or null;
  checksumBinary = if singleBinary == null then "sha256sum" else "coreutils";
in
context.mkSuite {
  inherit package;
  tools = package.specification.environment.tools ++ [ package.tvp.declaredDependencies.binutils ];
  tests = {
    stdbuf = {
      tools = package.specification.environment.tools ++ [ package.tvp.cc ];
      script = ''
        cat > buffering.c <<'C'
        #include <stdio.h>
        #include <stdlib.h>
        int main(void) { fputs("buffered", stdout); _Exit(0); }
        C
        "$CC" buffering.c -o buffering
        ./buffering > without
        test ! -s without
        LD_DEBUG=libs ${package}/bin/stdbuf -o0 ./buffering > with 2> loader
        test "$(cat with)" = buffered
        grep -F 'calling init: ${package}/libexec/coreutils/libstdbuf.so' loader >&2
        echo installed-stdbuf-helper
      '';
      expected = "installed-stdbuf-helper";
    };
    version = {
      script = ''
        ${package}/bin/sort --version | head -1 | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?'
      '';
      expected = package.version;
    };
    operation = {
      script = ''
        printf 'b\na\nb\n' | ${package}/bin/sort -u
        ${package}/bin/factor 18446744073709551617
      '';
      expected = "a\nb\n18446744073709551617: 274177 67280421310721";
    };
  }
  // lib.optionalAttrs (features.openssl or false) {
    openssl-checksum = {
      script = ''
        readelf -d ${package}/bin/${checksumBinary} | grep -E 'NEEDED.*libcrypto\.so' >&2
        printf abc | ${package}/bin/sha256sum
      '';
      expected = "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad  -";
    };
  }
  // lib.optionalAttrs ((package.specification.installedInterface.extraPrograms or [ ]) != [ ]) {
    extra-commands = {
      script = ''
        test "$(${package}/bin/arch)" = x86_64
        test -n "$(${package}/bin/hostname)"
        test "$(${package}/bin/kill -l TERM)" = 15
        ${package}/bin/uptime --version | head -n1 | grep -F ${lib.escapeShellArg package.version} >&2
        echo enabled-commands
      '';
      expected = "enabled-commands";
    };
  }
  // lib.optionalAttrs (singleBinary != null) {
    single-binary = {
      script = ''
        ${package}/bin/coreutils --list | grep -Fx sort >&2
        ${lib.optionalString (singleBinary == "shebangs") ''
          head -n1 ${package}/bin/sort | grep -Fx '#!${package}/bin/coreutils --coreutils-prog-shebang=sort' >&2
        ''}
        ${lib.optionalString (singleBinary == "symlinks") ''
          test -L ${package}/bin/sort
          test "$(readlink -f ${package}/bin/sort)" = ${package}/bin/coreutils
        ''}
        printf 'b\na\nb\n' | ${package}/bin/coreutils sort -u
      '';
      expected = "a\nb";
    };
  };
}

// lib.optionalAttrs (features.xattr or false) {
  installed-xattr = (import ../../../../lib/tests/recorded.nix) {
    inherit package;
    name = "installed-xattr";
    tools = package.specification.environment.tools ++ [
      package.tvp.cc
      package.tvp.declaredDependencies.binutils
      package.tvp.declaredDependencies.attr
    ];
    script = ''
      mkdir "$out"
      readelf -d ${package}/bin/${if singleBinary == null then "cp" else "coreutils"} \
        | grep -F 'Shared library: [libattr.so.1]' > "$out/linkage.log"
      "$CC" ${../../../../lib/tests/filesystem-capabilities.c} -o preflight
      rc=0
      ./preflight xattrs > "$out/preflight.log" 2>&1 || rc=$?
      case "$rc" in
        0) ;;
        77) echo 'SKIP independent kernel xattr preflight unavailable' > "$out/status"; exit 0 ;;
        *) cat "$out/preflight.log" >&2; exit "$rc" ;;
      esac
      printf data > sample
      setfattr -n user.tvp -v preserved sample
      ${package}/bin/cp --preserve=xattr sample copy
      getfattr --only-values -n user.tvp copy > "$out/copied-xattr"
      printf preserved > expected-xattr
      cmp expected-xattr "$out/copied-xattr"
      echo PASS > "$out/status"
    '';
  };
}

// import ../../../../lib/tests/command-nls.nix {
  inherit package locale;
  command = "sort";
}

// import ../../../../lib/tests/command-acl.nix {
  inherit package;
  operation = ''
    ${package}/bin/cp -p sample copy
    mv copy sample
  '';
}

// import ../../../../lib/tests/current-command-source-edit.nix { inherit package lib context; }

// lib.optionalAttrs (package.specification.upstreamCheck.enabled or true) {
  upstream = context.mkUpstream { inherit package; };
}
