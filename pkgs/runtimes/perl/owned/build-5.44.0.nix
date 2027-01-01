# Native shared Perl. Config and ExtUtils retain the real development tool paths.
{
  tvp,
  lib,
  base,
  src,
  version,
  bash,
  coreutils,
  gnumake,
  gnutar,
  gzip,
  findutils,
  sed,
  grep,
  gawk,
  diffutils,
  python,
  binutils,
  patchelf,
  doCheck ? true,
}:
let
  inherit (tvp.builder) steps outputs;
in
final:
let
  environment = final.base.environment final.environment;
  command = steps.command {
    base = final.base;
    environment = final.environment;
  };
  make = ''${gnumake}/bin/make -j"$NIX_BUILD_CORES" SHELL=${final.bash}/bin/bash'';
  rpaths = outputs.rpaths {
    inherit python binutils patchelf;
    base = final.base;
    paths = [
      "bin"
      "lib"
    ];
    elfKinds = [ "runtime" ];
    libraries = final.runtime.libraries;
  };
in
{
  pname = "perl";
  inherit
    base
    src
    version
    bash
    coreutils
    doCheck
    ;
  environment = {
    tools = [
      gnumake
      sed
      grep
      gawk
      diffutils
      findutils
    ];
    libraries = [ ];
  };
  runtime.libraries = [ ];
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      inherit gzip findutils;
      tar = gnutar;
      compression = "gzip";
    })
    (steps.shebangs {
      name = "perl.prepare";
      inherit python;
      paths = [
        "Configure"
        "hints"
      ];
      names = [ "sh" ];
      interpreter = "${final.bash}/bin/bash";
    })
    {
      name = "perl.test-tools";
      cwd = "source";
      tools = [ python ];
      enabled = final.doCheck;
      # Pod::Html's fixture changes expect_fail semantics when neither hardcoded
      # host diff path exists. Bind the real declared diff, retaining its tests.
      run = ''
        ${python}/bin/python3 -B - <<'PY'
        from pathlib import Path
        p = Path('ext/Pod-Html/t/lib/Testing.pm')
        text = p.read_text()
        old = "my $diff = '/bin/diff';"
        assert text.count(old) == 1
        p.write_text(text.replace(old, "my $diff = '${diffutils}/bin/diff';"))
        PY
      '';
    }
    (command "perl.configure" ''
      export SHELL=${final.bash}/bin/bash CONFIG_SHELL=${final.bash}/bin/bash
      ${final.bash}/bin/bash ./Configure -des -Dprefix="$out" -Duseshrplib \
        '-Dlocincpth= ' '-Dloclibpth= ' -Dcc="$CC" -Dld="$CC" \
        -Dar="$AR" -Dnm="$NM" -Dranlib="$RANLIB" -Dmake=${gnumake}/bin/make \
        -Dsh=${final.bash}/bin/bash
    '')
    (command "perl.build" make)
    (
      (command "perl.check" ''TEST_JOBS="$NIX_BUILD_CORES" ${make} test_harness'')
      // {
        enabled = final.doCheck;
      }
    )
    (command "perl.install" "${make} install")
    (
      rpaths
      // {
        # installperl makes libperl and XS read-only. Restore their modes even if
        # finalization fails; runtime edits apply to the interpreter and libraries.
        run = ''
          ${python}/bin/python3 -B - "$out" ${lib.escapeShellArg rpaths.run} <<'PY'
          from pathlib import Path
          import stat
          import subprocess
          import sys
          modes = []
          try:
              for path in (Path(sys.argv[1]) / 'lib').rglob('*'):
                  if path.is_symlink() or not path.is_file():
                      continue
                  with path.open('rb') as stream:
                      header = stream.read(18)
                  if header[:4] == b'\x7fELF' and int.from_bytes(header[16:18], 'little') in (2, 3):
                      mode = stat.S_IMODE(path.stat().st_mode)
                      modes.append((path, mode))
                      path.chmod(mode | stat.S_IWUSR)
              subprocess.run(['${final.bash}/bin/bash', '-euc', sys.argv[2]], check=True)
          finally:
              for path, mode in modes:
                  path.chmod(mode)
          PY
        '';
      }
    )
  ];
  meta = {
    description = "Native shared Perl interpreter and development interface";
    license = lib.licenses.artistic1;
    platforms = [ "x86_64-linux" ];
    mainProgram = "perl";
  };
}
