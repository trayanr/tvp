# Native System.Time consumers use the real MicroHs makeFFI generation path.
# Its C/link arguments precede generated source objects, so force inclusion of
# this small GNU static provider instead of relying on early archive ordering.
set -eu
executable="$(@COREUTILS@/bin/readlink -f -- "$0")"
prefix="${executable%/bin/mhs-old-time}"
if test "$prefix" = "$executable"; then
  printf '%s\n' 'cannot locate installed old-time provider root' >&2
  exit 1
fi
exec @MICROHS@/bin/mhs -a -i -i. \
  -i"$prefix/lib/old-time-bootstrap/src" \
  -i@OLD_LOCALE@/lib/old-locale-bootstrap/src -i@MICROHS@/lib \
  -optc -D_GNU_SOURCE -optc -I"$prefix/include/old-time-bootstrap" \
  -optc -include -optc HsTime.h \
  -optl -Wl,--whole-archive \
  -optl "$prefix/lib/old-time-bootstrap/liboldtime.a" \
  -optl -Wl,--no-whole-archive \
  "$@"
