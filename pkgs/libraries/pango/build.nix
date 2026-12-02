{
  tvp,
  lib,
  base,
  src,
  version,
  cairo,
  fontconfig,
  freetype,
  fribidi,
  glib,
  harfbuzz,
  meson,
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  paths = [
    "bin"
    "lib"
  ];
in
{
  pname = "pango";
  inherit
    base
    src
    version
    cairo
    fontconfig
    freetype
    fribidi
    glib
    harfbuzz
    meson
    ;
  inherit (tools) bash coreutils;
  outputs = [ "out" ];
  environment = {
    tools = [
      final.meson
      tools.ninja
      glib
      tools.python
    ];
    libraries = with final; [
      cairo
      fontconfig
      freetype
      fribidi
      glib
      harfbuzz
    ];
  };
  runtime.libraries = final.environment.libraries;
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "xz";
    })
    {
      name = "pango.fontconfig-header";
      cwd = "source";
      tools = [
        tools.grep
        tools.sed
      ];
      run = ''
        # Fontconfig 2.18 declares FcFreeTypeQueryAll in its FreeType header.
        file=pango/pangofc-fontmap.c
        test "$(${tools.grep}/bin/grep -Fxc '#include <hb-ft.h>' "$file")" = 1
        ${tools.sed}/bin/sed -i '/^#include <hb-ft[.]h>$/a\#include <fontconfig/fcfreetype.h>' "$file"
      '';
    }
    (command "pango.configure" ''
      export LDFLAGS="''${LDFLAGS-} -Wl,-rpath,$out/lib"
      meson setup build --prefix="$out" --libdir=lib --buildtype=release --wrap-mode=nodownload \
        -Ddefault_library=shared -Dintrospection=disabled -Dbuild-testsuite=false \
        -Dbuild-examples=false -Dfontconfig=enabled -Dfreetype=enabled -Dcairo=enabled
    '')
    (command "pango.build" ''ninja -C build -j"$NIX_BUILD_CORES"'')
    (command "pango.install" "meson install -C build --no-rebuild")
    (steps.split "pango.finalize")
    (outputs.copyArtifacts { outputs = final.outputs; })
    {
      name = "pango.relocate";
      tools = [
        tools.patchelf
        tools.python
      ];
      # libpango embeds the configuration and library directories in its ELF data.
      run = ''
        ${tools.python}/bin/python3 -B ${../../../lib/relocate.py} "$out" "$TVP_ARTIFACT_ROOT" \
          ${tools.patchelf}/bin/patchelf
      '';
    }
    (outputs.strip { inherit paths; })
    (outputs.rpaths {
      inherit paths;
      libraries = final.runtime.libraries;
    })
    (outputs.development { libraries = final.environment.libraries; })
    (outputs.checkPaths { inherit paths; })
  ];
  meta = {
    description = "Text layout and rendering library";
    homepage = "https://www.pango.org/";
    license = lib.licenses.lgpl21Plus;
    platforms = [ "x86_64-linux" ];
  };
}
