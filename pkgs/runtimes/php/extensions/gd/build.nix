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
  zlib,
  libpng,
  libjpeg-turbo,
  libwebp,
  freetype,
  configureOptions ? [ ],
  patches ? [ ],
  libraries ? [ ],
  loader ? "extension",
  extensionMeta ? { },
  sourceMode ? "archive",
  compression ? "gzip",
}:
final:
let
  procedure =
    import ../build-bundled.nix
      (builtins.removeAttrs args [
        "zlib"
        "libpng"
        "libjpeg-turbo"
        "libwebp"
        "freetype"
      ])
      (
        final
        // {
          configureOptions = final.configureOptions ++ [
            "--enable-gd"
            "--with-jpeg"
            "--with-webp"
            "--with-freetype"
          ];
          libraries = [
            final.zlib
            final.libpng
            final.libjpeg-turbo
            final.libwebp
            final.freetype
          ]
          ++ final.libraries;
        }
      );
in
procedure
// {
  inherit
    zlib
    libpng
    libjpeg-turbo
    libwebp
    freetype
    ;
  # PHP 8.6's bundled GD also links FreeType's bzip2 provider directly.
  # Its loader therefore needs that provider in GD's own RUNPATH.
  runtime.libraries =
    procedure.runtime.libraries
    ++ lib.optionals (lib.versionAtLeast final.php.version "8.6") [
      final.freetype.specification.bzip2
    ];
}
