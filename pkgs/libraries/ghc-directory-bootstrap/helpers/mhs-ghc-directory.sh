# Compile consumers against the complete Directory and actual old-time sources.
# MicroHs passes native link options before generated objects, so include both
# small native providers explicitly through the GNU whole-archive contract.
set -eu
executable="$(@COREUTILS@/bin/readlink -f -- "$0")"
prefix="${executable%/bin/mhs-ghc-directory}"
if test "$prefix" = "$executable"; then
  printf '%s\n' 'cannot locate installed GHC Directory root' >&2
  exit 1
fi
exec @MICROHS@/bin/mhs -a -i -i. \
  -i"$prefix/lib/ghc-directory-bootstrap/src" \
  -i@OLD_TIME@/lib/old-time-bootstrap/src \
  -i@OLD_LOCALE@/lib/old-locale-bootstrap/src -i@MICROHS@/lib \
  -optc -D_GNU_SOURCE -optc -I"$prefix/include/ghc-directory-bootstrap" \
  -optc -I@OLD_TIME@/include/old-time-bootstrap \
  -optc -include -optc tvp_ghc_directory.h \
  -optc -include -optc HsTime.h \
  -optl -Wl,--whole-archive \
  -optl "$prefix/lib/ghc-directory-bootstrap/libghcdirectory.a" \
  -optl @OLD_TIME@/lib/old-time-bootstrap/liboldtime.a \
  -optl -Wl,--no-whole-archive \
  "$@"
