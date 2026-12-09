# Run the installed complete System.Time module with the declared primitive
# interpreter and locale provider. Source roots precede bundled old modules.
set -eu
executable="$(@COREUTILS@/bin/readlink -f -- "$0")"
prefix="${executable%/bin/runhugs-old-time}"
if test "$prefix" = "$executable"; then
  printf '%s\n' 'cannot locate installed Hugs old-time provider root' >&2
  exit 1
fi
exec @HUGS@/bin/runhugs -98 \
  "-P$prefix/lib/old-time-bootstrap/src:@OLD_LOCALE@/lib/old-locale-bootstrap/src:.:{Hugs}/packages/*" \
  "$@"
