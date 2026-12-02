{
  package,
  lib,
  context,
}:
let
  deps = package.tvp.deps;
  zlib = package.tvp.declaredTestDependencies.zlib;
  standalone = ./fixtures/standalone;
  wrap = ./fixtures/wrap;
in
context.mkSuite {
  inherit package;
  tools = [
    package.specification.ninja
    package.specification.cmake
    package.specification.pkg-config
    package.specification.gnutar
    (deps.python.specification.xz or deps.python.specification.base.tools.xz)
  ];
  libraries = [ zlib ];
  tests = {
    profile = {
      script = "test -s ${
        (import
          (
            if package.version == "1.12.1" then
              ./current-native-profile.nix
            else
              ./current-older-native-profile.nix
          )
          {
            inherit package lib context;
          }
        ).evidence
      }/summary.json; printf qualified";
      expected = "qualified";
    };
    version = {
      script = "meson --version";
      expected = package.version;
    };
    phases = {
      script = ''
        cp -R ${./fixtures} project
        chmod -R u+w project
        ${package.specification.helperPython}/bin/python3 - <<'PYTHON'
        from pathlib import Path
        p = Path('project/meson.build')
        p.write_text(p.read_text().replace('install_rpath:', "build_rpath: join_paths(get_option('prefix'), get_option('libdir')), install_rpath:"))
        PYTHON
        meson setup build project --prefix="$PWD/installed" --libdir=lib >&2
        meson compile -C build >&2
        meson test -C build --print-errorlogs >&2
        meson install -C build --no-rebuild >&2
        env -i installed/bin/answer
      '';
      expected = "42";
    };
    introspection = {
      script = ''
        meson setup build ${standalone} >&2
        meson introspect --targets build > info.json
        ${package.runtime.python}/bin/python3 -c 'import json; d=json.load(open("info.json")); assert any(t["name"] == "answer" and t["type"] == "executable" for t in d); print(42)'
      '';
      expected = "42";
    };
    standalone = {
      script = ''
        cp -R ${standalone} project
        chmod -R u+w project
        meson setup build project >&2
        meson compile -C build >&2
        meson test -C build --print-errorlogs >&2
        ./build/answer
      '';
      expected = "42";
    };
    wrap-archive = {
      script = ''
        cp -R ${wrap} project
        chmod -R u+w project
        mkdir -p project/subprojects/packagecache
        tar -cJf project/subprojects/packagecache/chilpackage.specification.tar.xz -C project child
        digest=$(sha256sum project/subprojects/packagecache/chilpackage.specification.tar.xz); digest=''${digest%% *}
        cat > project/subprojects/child.wrap <<EOF
        [wrap-file]
        directory = child
        source_filename = chilpackage.specification.tar.xz
        source_url = https://invalid.example/chilpackage.specification.tar.xz
        source_hash = $digest
        EOF
        rm -rf project/child
        meson setup build project --wrap-mode=nodownload >&2
        meson compile -C build >&2
        meson test -C build --print-errorlogs >&2
        ./build/answer
      '';
      expected = "42";
    };
    zipapp = {
      script = ''
        ${package.runtime.python}/bin/python3 -I - <<'PYTHON'
        import zipfile
        z = zipfile.ZipFile('${package}/libexec/meson.pyz')
        entries = z.infolist()
        assert len(entries) > 100
        assert all(i.compress_type == zipfile.ZIP_DEFLATED for i in entries if not i.is_dir())
        assert z.namelist() == sorted(z.namelist())
        assert len({i.date_time for i in entries}) == 1
        assert z.testzip() is None
        print('compressed')
        PYTHON
      '';
      expected = "compressed";
    };
    zipapp-reproducibility = {
      tools = [ package.runtime.python ];
      script = ''
        ${package.runtime.python}/bin/python3 -B ${./zipapp-reproducibility.py} \
          ${../owned/normalize-zipapp.py}
      '';
      expected = "zipapp-reproducible";
    };
  };
}

// {
  constructor = import ../../current-frontend-contract.nix { inherit package lib context; };
}
