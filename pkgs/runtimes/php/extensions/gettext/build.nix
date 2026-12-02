args@{
  tvp,
  lib,
  base,
  src,
  version,
  php,
  extensionName,
  phpCompatibility,
  autoconf,
  automake,
  libtool,
  configureOptions ? [ ],
  patches ? [ ],
  libraries ? [ ],
  loader ? "extension",
  extensionMeta ? { },
  sourceMode ? "archive",
  compression ? "gzip",
}:
final:
import ../build-bundled.nix args (
  final
  // {
    # GNU libc supplies libintl.h and the gettext symbols on this platform.
    configureOptions = final.configureOptions ++ [ "--with-gettext=${lib.getDev final.base.libc}" ];
    # Since PHP 8.5, configure references the locale through the full source tree.
    patches =
      final.patches
      ++ lib.optional (lib.versionAtLeast final.php.version "8.5") ./standalone-locale-path.patch;
  }
)
