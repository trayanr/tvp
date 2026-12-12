{
  lib,
  bash,
  fetchurl,
  gnupatch,
  gnutar,
  xz,
  gnused,
  gnuLibc,
}:
let
  version = "16.2.0";
  src = fetchurl {
    url = "mirror://gnu/gcc/gcc-${version}/gcc-${version}.tar.xz";
    hash = "sha256-5nOOKVl/czJwcxqpBgDzf/3ARQed/CfsfoGSzIEIXD4=";
  };
  patches = [
    (fetchurl {
      name = "regular-libdir-includedir.patch";
      # Verified normalized diff; the provenance URL returns an mbox email.
      url = "file://${../gcc/regular-libdir-includedir.patch}";
      hash = "sha256-Cn7rvg1FI7H/26GzSe4pv5VW/gvwbwGqivAqEeawkwk=";
    })
    ../gcc/configure-skip-target-libs-hooks.patch
  ];
in
{
  inherit src version;
  monorepoSrc =
    bash.runCommand "tvp-bootstrap-gcc-${version}-gnu-src"
      {
        nativeBuildInputs = [
          gnutar
          gnupatch
          xz
          gnused
        ];
      }
      ''
        # Unpack
        mkdir $out/
        tar xf ${src} --directory=$out/ --strip-components=1

        # Patch
        cd $out/
        ${lib.concatMapStringsSep "\n" (f: "patch -Np1 -i ${f}") patches}

        # Keep upstream GNU target selection; no musl loader substitutions.
        sed -i 's|#define STANDARD_STARTFILE_PREFIX_2 "/usr/lib/"|#define STANDARD_STARTFILE_PREFIX_2 ""|' gcc/gcc.cc

        ${lib.optionalString (gnuLibc != null) ''
          # Native G stage binds GNU loader definitions only; source is separate
          # from the no-libc compiler and all previous musl configurations.
          sed -i 's|^\(#define GLIBC_DYNAMIC_LINKER[A-Z0-9]* \)"[^"]*"|\1"${gnuLibc}/lib/ld-linux-x86-64.so.2"|' \
            gcc/config/i386/linux64.h gcc/config/linux.h
        ''}

        # Ensure gengtype-lex is not rebuilt from .y; we have no yacc at this stage.
        touch gcc/gengtype-lex.cc
      '';
  meta = {
    description = "GNU Compiler Collection, version ${version}";
    homepage = "https://gcc.gnu.org";
    license = lib.licenses.gpl3Plus;
    teams = [ lib.teams.minimal-bootstrap ];
    platforms = lib.platforms.unix;
  };
}
