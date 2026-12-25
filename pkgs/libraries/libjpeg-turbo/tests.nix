{
  package,
  context,
  lib,
}:
let
  specification = package.specification;
  inherit (specification) buildFeatures installedInterface;
  inherit (specification.base) tools;
  binutils = specification.base.compiler.bintools;
in
context.mkSuite {
  inherit package;
  libraries = [ package ];
  tests = {
    consumer = {
      tools = [
        tools.pkg-config
      ]
      ++ lib.optionals buildFeatures.commandLine [
        binutils
        tools.grep
      ];
      script = ''
        "$CC" ${./consumer.c} $(pkg-config --cflags --libs libjpeg) -o consumer
        ./consumer
      ''
      + lib.optionalString buildFeatures.commandLine ''
        readelf -d ./consumer > dynamic
        grep -Fq '[${installedInterface.jpegSoname}]' dynamic
      '';
      expected = "jpeg";
    };
  }
  // lib.optionalAttrs buildFeatures.static {
    static-codecs = {
      tools = [
        tools.pkg-config
        binutils
        tools.grep
      ];
      script = ''
        "$CC" $(pkg-config --cflags libjpeg) ${./consumer.c} \
          ${package}/lib/libjpeg.a -lm -o static-jpeg
        test "$(./static-jpeg)" = jpeg

        "$CC" ${./turbojpeg-lossless.c} $(pkg-config --cflags --libs libturbojpeg) -o shared-turbojpeg
        test "$(./shared-turbojpeg)" = jpeg16
        "$CC" $(pkg-config --cflags libturbojpeg) ${./turbojpeg-lossless.c} \
          ${package}/lib/libturbojpeg.a $(pkg-config --libs zlib) -lm -o static-turbojpeg
        readelf -d ./static-jpeg > dynamic
        readelf -d ./static-turbojpeg >> dynamic
        if grep -Eq '\[lib(turbo)?jpeg\.so' dynamic; then
          printf '%s\n' 'Static codec consumer unexpectedly links a shared JPEG library' >&2
          exit 1
        fi
        ./static-turbojpeg
      '';
      expected = "jpeg16";
    };
  }
  // lib.optionalAttrs buildFeatures.commandLine {
    png-roundtrip = {
      tools = [ tools.diffutils ];
      script = ''
        printf 'P5\n2 2\n255\n\000\100\200\377' > input.pgm
        cjpeg -lossless 1 -outfile input.jpg input.pgm
        djpeg -png -outfile decoded.png input.jpg
        cjpeg -lossless 1 -outfile roundtrip.jpg decoded.png
        djpeg -pnm -outfile roundtrip.pgm roundtrip.jpg
        cmp input.pgm roundtrip.pgm
        printf '%s\n' png-roundtrip
      '';
      expected = "png-roundtrip";
    };
  };
}
