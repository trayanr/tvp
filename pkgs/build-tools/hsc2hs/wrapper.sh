# The native program owns parsed CLI defaults and explicit caller overrides.
set -eu
executable="$(@COREUTILS@/bin/readlink -f -- "$0")"
prefix="${executable%/bin/hsc2hs}"
if test "$prefix" = "$executable"; then
  printf '%s\n' 'cannot locate installed hsc2hs root' >&2
  exit 1
fi
exec "$prefix/libexec/hsc2hs-bin" "$@"
