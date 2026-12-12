# Installed controls for the full public glibc profile.
{
  package,
  lib,
  context,
}:
let
  glibc = package;
  spec = package.specification;
  inherit (spec) gcc binutils;
  toolchainFlags = "-B${binutils}/bin/ -B${glibc}/lib/ -isystem ${glibc}/include -L${glibc}/lib -Wl,-rpath-link,${glibc}/lib -Wl,-rpath-link,${gcc}/lib";
  flags = "${toolchainFlags} -Wl,-dynamic-linker,${glibc}/${glibc.platform.dynamicLinker} -Wl,-rpath,${glibc}/lib -Wl,-rpath,${gcc}/lib";
  clean = ''
    unset NIX_CFLAGS_COMPILE NIX_CFLAGS_LINK NIX_LDFLAGS
    unset CPATH C_INCLUDE_PATH CPLUS_INCLUDE_PATH LIBRARY_PATH
  '';
  reboundTools = glibc.mkTools { inherit (spec) base bash perl; };
  testTools = [
    spec.coreutils
    gcc
    binutils
    spec.grep
    spec.gawk
    spec.sed
  ];
in
context.mkSuite {
  inherit package;
  tools = testTools;
  tests = {
    version = {
      script = "${glibc.bin}/bin/getconf GNU_LIBC_VERSION";
      expected = "glibc ${glibc.version}";
    };
    runtime = {
      script = clean + ''
        ${gcc}/bin/gcc ${flags} ${./fixtures/runtime.c} -pthread -ldl -lm -o runtime
        ${binutils}/bin/readelf -l runtime | grep -F '${glibc}/${glibc.platform.dynamicLinker}' >&2
        ./runtime ${glibc.version}
      '';
      expected = "ok";
    };
    static = {
      script = clean + ''
        ${gcc}/bin/gcc ${flags} -static ${./fixtures/static.c} -o static
        test -z "$(${binutils}/bin/readelf -l static | grep INTERP)"
        ./static
      '';
      expected = "42";
    };
    tools = {
      script = ''
        printf hello | ${glibc.bin}/bin/iconv -f UTF-8 -t UTF-16LE | ${glibc.bin}/bin/iconv -f UTF-16LE -t UTF-8
        printf '\n'
      '';
      expected = "hello";
    };
    ldd = {
      tools = testTools ++ [ reboundTools ];
      script = clean + ''
        ${gcc}/bin/gcc ${flags} ${./fixtures/static.c} -o dynamic
        PATH=/no-tools ${reboundTools}/bin/ldd ./dynamic | awk '/libc.so.6 =>/ { print $3 }'
      '';
      expected = "${glibc}/lib/libc.so.6";
    };
    static-pie = {
      script = clean + ''
        ${gcc}/bin/gcc ${toolchainFlags} -fPIE -static-pie ${./fixtures/static.c} -o static-pie
        ${binutils}/bin/readelf -h static-pie | grep -E 'Type:.*DYN' >&2
        test -z "$(${binutils}/bin/readelf -l static-pie | grep INTERP)"
        test -z "$(${binutils}/bin/readelf -d static-pie | grep NEEDED)"
        ./static-pie
      '';
      expected = "42";
    };
    locale-headers = {
      script = clean + ''
        ${gcc}/bin/gcc ${flags} ${./fixtures/locale-headers.c} -o locale-headers
        ./locale-headers
        LOCPATH=${glibc}/lib/locale LC_ALL=C.UTF-8 ${glibc.bin}/bin/locale charmap
      '';
      expected = "ok\nUTF-8";
    };
    loader-hardening = {
      tools = testTools ++ [ spec.python3Minimal ];
      script = ''
        ${binutils}/bin/readelf -d ${glibc}/lib/libc.so.6 > libc.dynamic
        ${binutils}/bin/readelf -l ${glibc}/lib/libc.so.6 > libc.programs
        grep -E 'BIND_NOW|FLAGS.*NOW' libc.dynamic >&2
        grep GNU_RELRO libc.programs >&2
        ${binutils}/bin/readelf -Ws ${glibc}/lib/libc.so.6 | grep __stack_chk_fail >&2
        ${binutils}/bin/objdump -d ${glibc}/lib/libc.so.6 > libc.instructions
        grep -E 'call.*<__stack_chk_fail' libc.instructions >&2
        ${glibc}/${glibc.platform.dynamicLinker} --list-diagnostics > diagnostics
        grep -F 'path.prefix="${glibc}"' diagnostics >&2
        grep -F 'path.sysconfdir="${glibc}/etc"' diagnostics >&2
        ${glibc.bin}/bin/ld.so --list-diagnostics > alias.diagnostics
        grep -F 'path.prefix="${glibc}"' alias.diagnostics >&2
        ${spec.python3Minimal}/bin/python3 -B - <<'PY'
        from pathlib import Path
        loader = Path('${glibc}/${glibc.platform.dynamicLinker}').read_bytes()
        for path in ('${glibc}/etc/ld.so.preload', '${glibc}/etc/ld.so.cache'):
            assert path.encode() + b'\0' in loader, path
        PY
        printf ok
      '';
      expected = "ok";
    };
    output-layout = {
      tools = testTools ++ [ spec.diffutils ];
      script = ''
        test "$(readlink ${glibc}/lib64)" = lib
        test ! -e ${glibc}/bin
        test ! -e ${glibc}/sbin
        for file in include/stdio.h include/linux/version.h include/asm/unistd.h \
          lib/libc.so.6 lib/libc.so lib/libc.a lib/libc_nonshared.a lib/crt1.o lib/Scrt1.o lib/rcrt1.o \
          lib/crti.o lib/crtn.o lib/libm.so.6 lib/libmvec.so.1 lib/gconv/gconv-modules \
          share/i18n/locales/C share/i18n/charmaps/UTF-8.gz; do
          test -s ${glibc}/$file
        done
        test -d ${glibc}/lib/locale/C.utf8
        test "$(readlink ${glibc.bin}/bin/ld.so)" = '${glibc}/${glibc.platform.dynamicLinker}'
        # NAR transfer preserves bytes and behavior, not cross-output inodes.
        for name in POSIX_V6_LP64_OFF64 XBS5_LP64_OFF64 POSIX_V7_LP64_OFF64; do
          cmp ${glibc.bin}/bin/getconf ${glibc}/libexec/getconf/$name
          test "$(${glibc}/libexec/getconf/$name GNU_LIBC_VERSION)" = 'glibc ${glibc.version}'
          test "$(${glibc.bin}/bin/getconf -v "$name" GNU_LIBC_VERSION)" = 'glibc ${glibc.version}'
        done
        for file in bin/ld.so bin/ldd bin/mtrace bin/getconf bin/localedef bin/locale bin/iconv \
          bin/sprof bin/pldd bin/tzselect bin/zdump sbin/ldconfig sbin/iconvconfig sbin/nscd sbin/zic; do
          test -x ${glibc.bin}/$file
        done
        printf ok
      '';
      expected = "ok";
    };
    rebound-tools = {
      tools = testTools ++ [ reboundTools ];
      script = ''
        PATH=/no-tools ${reboundTools}/bin/ldd --version > ldd-version
        PATH=/no-tools ${reboundTools}/bin/mtrace --version > mtrace-version
        head -1 ldd-version
        head -1 mtrace-version
        grep -F 'eval "exec ${spec.perl}/bin/perl -S $0 $@"' ${reboundTools}/bin/mtrace >&2
      '';
      expected = "ldd (GNU libc) ${glibc.version}\nmtrace (GNU libc) ${glibc.version}";
    };
  };
}
