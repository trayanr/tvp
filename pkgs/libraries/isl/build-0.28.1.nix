{
  tvp,
  lib,
  base,
  src,
  version,
  gmp ? null,
  bindingPython,
  integerBackend ? "gmp",
  doCheck ? true,
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  checkpoint = "nix-support/isl-build-tree";
  withGmp = final.integerBackend == "gmp";
  libraries = lib.optional withGmp final.gmp;
  pythonLayout = "lib/python${lib.versions.majorMinor final.bindingPython.version}/site-packages";
  make = ''${tools.gnumake}/bin/make -j"$NIX_BUILD_CORES" SHELL=${tools.bash}/bin/bash'';
in
{
  pname = "isl";
  inherit
    base
    src
    version
    gmp
    bindingPython
    integerBackend
    doCheck
    ;
  inherit (tools) bash coreutils;
  installedInterface = {
    sonameMajor = "23";
    cppBindings = true;
    pythonBindings = true;
    gdbPrinters = true;
  };
  development = output: {
    pythonModuleDirectory = "${output}/${pythonLayout}";
  };
  configureFlags =
    assert lib.elem final.integerBackend [ "gmp" "imath" "imath-32" ];
    assert !withGmp || final.gmp != null;
    [
      "--with-int=${final.integerBackend}"
      "--without-clang"
      "--enable-shared"
      "--enable-static"
    ]
    ++ lib.optionals withGmp [
      "--with-gmp=system"
      "--with-gmp-prefix=${lib.getDev final.gmp}"
    ];
  environment = {
    tools = with tools; [
      gnumake
      findutils
      sed
      grep
      gawk
      diffutils
      gnutar
      gzip
      python
      final.bindingPython
    ];
    inherit libraries;
  };
  runtime = {
    inherit libraries;
    python = final.bindingPython;
  };
  plan = steps.sequence [
    (steps.unpack { src = final.src; })
    (command "isl.validate-source" ''
      ${tools.python}/bin/python3 -B ${./validate-source.py} "$PWD" '{}' validate-source
      test "$(cat GIT_HEAD_ID)" = isl-${final.version}
    '')
    (steps.prepareAutotools { name = "isl.prepare"; })
    (command "isl.configure" ''
      export CONFIG_SHELL=${tools.bash}/bin/bash SHELL=${tools.bash}/bin/bash
      export PYTHON=${final.bindingPython}/bin/python3
      ./configure --prefix="$out" ${lib.escapeShellArgs final.configureFlags}
    '')
    (command "isl.build" make)
    (command "isl.install" ''
      ${make} install
      mkdir -p "$out/share/licenses/isl" "$out/share/doc/isl" "$out/nix-support" "$out/${pythonLayout}"
      cp LICENSE "$out/share/licenses/isl/"
      ${lib.optionalString (!withGmp) ''
        for header in imath imrat gmp_compat; do
          sed -n '1,/^[ ]*\*\//p' "imath/$header.h" > "$out/share/licenses/isl/$header.txt"
        done
      ''}
      cp doc/manual.pdf "$out/share/doc/isl/"
      cp interface/isl.py "$out/${pythonLayout}/"
      cp "$TVP_SOURCE_ROOT/source-date-epoch" "$out/nix-support/source-date-epoch"
    '')
    (command "isl.save-build-tree" ''
      ${tools.python}/bin/python3 -B ${../../../lib/build-checkpoint.py} "$TVP_SOURCE_ROOT" "$out/${checkpoint}"
    '')
    (steps.split "isl.finalize")
    (outputs.copyArtifacts { })
    {
      name = "isl.drop-build-tree";
      tools = [ tools.coreutils ];
      run = ''${tools.coreutils}/bin/rm -rf -- "$out/${checkpoint}"'';
    }
    (outputs.relocateText {
      paths = [
        "lib/pkgconfig/isl.pc"
        "lib/libisl.la"
      ];
    })
    {
      name = "isl.drop-private-imath-include";
      tools = [ tools.sed ];
      run = ''${tools.sed}/bin/sed -i 's| -I\./imath_wrap||g' "$out/lib/pkgconfig/isl.pc"'';
      enabled = !withGmp;
    }
    {
      name = "isl.bind-python-library";
      tools = [ tools.python ];
      run = ''
        ${tools.python}/bin/python3 -B ${./bind-python-library.py} "$out/${pythonLayout}/isl.py"
      '';
    }
    (outputs.libtool { paths = [ "lib/libisl.la" ]; })
    (outputs.strip { paths = [ "lib" ]; })
    (outputs.stripArchives { paths = [ "lib" ]; })
    (outputs.rpaths {
      libraries = final.runtime.libraries;
      dlopenDirectories = final.runtime.dlopenDirectories or [ ];
      paths = [ "lib" ];
    })
    (outputs.development { inherit libraries; })
    (outputs.checkSymlinks {
      paths = [
        "lib/libisl.so"
        "lib/libisl.so.${final.installedInterface.sonameMajor}"
      ];
    })
    (outputs.checkPaths { paths = [ "lib" ]; })
  ];
  upstreamPlan = artifact: [
    (steps.restoreCheckpoint {
      name = "isl.restore-build-tree";
      checkpoint = "${artifact}/${checkpoint}";
    })
  ];
  upstreamCheck =
    (command "isl.check" ''
      ${make} check || {
        status=$?
        if test -f test-suite.log; then cat test-suite.log >&2; fi
        exit "$status"
      }
    '')
    // {
      enabled = final.doCheck;
    };
  tvp.features = {
    inherit (final) doCheck integerBackend;
    shared = true;
    static = true;
    cxx = final.installedInterface.cppBindings;
    python = final.installedInterface.pythonBindings;
    gdb = final.installedInterface.gdbPrinters;
  };
  meta = {
    description = "Integer sets and relations library for polyhedral compilation";
    license = lib.licenses.mit;
  };
}
