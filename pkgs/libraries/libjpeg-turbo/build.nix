{
  tvp,
  lib,
  base,
  src,
  version,
  zlib ? null,
  jpegABI ? 62,
  buildFeatures ? { },
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  environment = final.base.environment final.environment;
  binaryPaths = [ "lib" ] ++ lib.optional final.buildFeatures.commandLine "bin";
  libraries = lib.optional (final.zlib != null) final.zlib;
in
{
  pname = "libjpeg-turbo";
  inherit
    base
    src
    version
    zlib
    jpegABI
    ;
  editableFeatures = [
    "commandLine"
    "static"
  ];
  buildFeatures = {
    static = false;
    commandLine = false;
  }
  // buildFeatures;
  inherit (tools) bash coreutils;
  environment = {
    tools = [ tools.cmake ];
    inherit libraries;
  };
  runtime.libraries = libraries;
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "gzip";
    })
    (steps.cmake {
      name = "libjpeg-turbo";
      inherit (environment) tools libraries env;
      inherit (tools) cmake;
      make = tools.gnumake;
      doCheck = false;
      cmakeFlags = [
        "-DENABLE_SHARED=ON"
        "-DENABLE_STATIC=${if final.buildFeatures.static then "ON" else "OFF"}"
        # Upstream x86-64 SIMD requires a NASM-compatible assembler.
        "-DWITH_SIMD=OFF"
        "-DWITH_TOOLS=${if final.buildFeatures.commandLine then "ON" else "OFF"}"
        "-DWITH_TESTS=OFF"
      ]
      ++ lib.optional (final.jpegABI == 70) "-DWITH_JPEG7=ON"
      ++ lib.optional (final.jpegABI == 80) "-DWITH_JPEG8=ON"
      ++ lib.optionals (final.zlib != null) [
        "-DWITH_SYSTEM_ZLIB=ON"
        "-DZLIB_ROOT=${final.zlib}"
      ];
    })
    (steps.split "libjpeg-turbo.finalize")
    (outputs.copyArtifacts { })
    (outputs.relocateText {
      paths = [
        "lib/pkgconfig/libjpeg.pc"
        "lib/pkgconfig/libturbojpeg.pc"
      ];
    })
    (outputs.strip { paths = binaryPaths; })
    (outputs.rpaths {
      paths = binaryPaths;
      libraries = final.runtime.libraries;
    })
    ((outputs.development { inherit libraries; }) // { enabled = final.zlib != null; })
    (outputs.checkPaths { paths = binaryPaths; })
  ];
  installedInterface.jpegSoname = "libjpeg.so.${
    toString (if final.jpegABI == 62 then final.jpegABI else final.jpegABI / 10)
  }";
  meta = {
    description = "JPEG codec with libjpeg and TurboJPEG interfaces";
    homepage = "https://libjpeg-turbo.org/";
    license = with lib.licenses; [
      ijg
      bsd3
      zlib
    ];
    platforms = [ "x86_64-linux" ];
  };
}
