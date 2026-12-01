{ package, context, ... }:
context.mkSuite {
  inherit package;
  tools = [
    package.specification.base.tools.pkg-config
    package.specification.base.tools.grep
    package.specification.base.tools.binutils
  ];
  libraries = [
    package
    package.specification.numa
  ];
  tests = {
    depths = {
      script = ''
        cat > depths.c <<'C'
        #include <stdio.h>
        #include <x265.h>
        int main(void) {
          const int depths[] = {8, 10, 12};
          for (unsigned i = 0; i < sizeof(depths) / sizeof(depths[0]); ++i) {
            const x265_api *api = x265_api_get(depths[i]);
            if (api == NULL || api->bit_depth != depths[i]) return 1;
          }
          puts("8 10 12");
          return 0;
        }
        C
        "$CC" $(pkg-config --cflags x265) depths.c -o depths $(pkg-config --libs x265)
        test "$(env -i ./depths)" = '8 10 12'
        # Also resolve all three depth APIs from the combined static archive.
        # Keep its private dependencies, without admitting a second shared x265.
        static_flags=$(pkg-config --libs --static x265)
        static_deps=()
        for flag in $static_flags; do
          if [[ "$flag" != -lx265 ]]; then static_deps+=("$flag"); fi
        done
        "$CXX" $(pkg-config --cflags x265) depths.c -o depths-static \
          ${package}/lib/libx265.a "''${static_deps[@]}"
        readelf -d depths-static > static-needed
        if grep -F 'Shared library: [libx265.so' static-needed >&2; then
          printf 'Static x265 consumer unexpectedly linked shared x265\n' >&2
          exit 1
        fi
        env -i ./depths-static
      '';
      expected = "8 10 12";
    };
    archive-index = {
      tools = [ package.specification.base.tools.python ];
      script = ''
        ${package.specification.base.tools.python}/bin/python3 -B - <<'PYTHON'
        from pathlib import Path
        for root in ('${package.artifact}', '${package}'):
            with (Path(root) / 'lib/libx265.a').open('rb') as archive:
                header = archive.read(68)
            assert header[:8] == b'!<arch>\n'
            assert header[8:24].rstrip() == b'/', 'expected archive symbol index'
            assert header[66:68] == b'`\n'
            assert int(header[24:36]) == 0, 'archive index retains build-clock time'
            assert int(header[36:42]) == int(header[42:48]) == 0
        print('deterministic-index')
        PYTHON
      '';
      expected = "deterministic-index";
    };
    encode = {
      script = ''
        x265 --version > version 2>&1
        grep -Fq 'encoder version ${package.version}' version
        dd if=/dev/zero of=frame.yuv bs=6144 count=1 status=none
        x265 --input-res 64x64 --fps 1 --frames 1 --preset ultrafast \
          --pools none --frame-threads 1 frame.yuv out.hevc >&2
        test -s out.hevc
        printf 'hevc-ok'
      '';
      expected = "hevc-ok";
    };
  };
}
