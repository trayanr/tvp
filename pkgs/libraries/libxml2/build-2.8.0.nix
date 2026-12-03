# 2.8.0 complete production profile; U consumes its private compiled checkpoint.
{
  tvp,
  lib,
  base,
  src,
  version,
  zlib,
  icu ? null,
  bindingPython ? null,
  liblzma,
  cStandard ? "gnu89",
  cFlags ? [ ],
  patches ? [ ],
  sourceLayout ? { },
  installedInterface ? {
    sonameMajor = "2";
  },
  doCheck ? true,
}:
final:
let
  context = tvp.builder.forBase final.base;
  inherit (context) steps outputs tools;
  environment = final.base.environment final.environment;
  command =
    name:
    steps.command {
      environment = final.environment;
    } "libxml2.${name}";
  make = ''${tools.gnumake}/bin/make -j"$NIX_BUILD_CORES" SHELL=${tools.bash}/bin/bash'';
  checkpoint = "nix-support/libxml2-build-tree";
  pythonEnabled = final.bindingPython != null;
  pythonLayout = "lib/python${lib.versions.majorMinor final.bindingPython.version}/site-packages";
  # Automake's bytecode rules otherwise embed the temporary install prefix.
  pythonMakeFlags = lib.optionalString pythonEnabled (
    " " + ''pythondir="$out/${pythonLayout}" pyexecdir="$out/${pythonLayout}" am__py_compile=:''
  );
  elfPaths = [
    "bin"
    "lib"
  ];
in
{
  pname = "libxml2";
  inherit
    base
    src
    version
    zlib
    icu
    bindingPython
    liblzma
    cStandard
    cFlags
    patches
    installedInterface
    doCheck
    ;
  sourceLayout = {
    icuConfigLinkFlags = false;
    icuTrueArgument = null;
    pythonFileDescriptorCheck = false;
    pythonTypeCheckConditions = false;
  }
  // sourceLayout;
  inherit (tools) bash coreutils;
  artifactName = "${final.pname}-${final.version}";
  configureFlags = [
    (if pythonEnabled then "--with-python=${final.bindingPython}/bin/python3" else "--without-python")
    "--with-zlib=${lib.getDev final.zlib}"
    "--with-lzma=${lib.getDev final.liblzma}"
  ]
  ++ lib.optional (final.icu != null) "--with-icu";
  development =
    output:
    lib.optionalAttrs pythonEnabled {
      pythonModuleDirectory = "${output}/${pythonLayout}";
    };
  environment = {
    tools = [
      tools.gnumake
      tools.sed
      tools.grep
      tools.gawk
      tools.diffutils
      tools.findutils
      tools.pkg-config
    ]
    ++ lib.optional (final.icu != null) final.icu
    ++ lib.optional pythonEnabled final.bindingPython;
    libraries = [
      final.zlib
      final.liblzma
    ]
    ++ lib.optional (final.icu != null) final.icu
    ++ lib.optional pythonEnabled final.bindingPython;
    overrides.values.CFLAGS = "-O2 -std=${final.cStandard} ${lib.concatStringsSep " " final.cFlags}";
  };
  runtime = {
    libraries = [
      final.zlib
      final.liblzma
    ]
    ++ lib.optional (final.icu != null) final.icu;
    shell = tools.bash;
  };
  productionPlan = steps.sequence [
    (steps.unpack { src = final.src; })
    (
      (command "prepare" (
        lib.optionalString (final.patches != [ ]) ''
          # Patch the shipped generator input and output together without
          # making Automake regenerate otherwise unchanged release files.
          timestamps="$(mktemp -d)"
          touch -r configure.ac "$timestamps/configure.ac"
          touch -r configure "$timestamps/configure"
          ${lib.concatMapStringsSep "\n" (
            p: "${tools.patch}/bin/patch --batch --fuzz=0 -p1 < ${p}"
          ) final.patches}
          touch -r "$timestamps/configure.ac" configure.ac
          touch -r "$timestamps/configure" configure
        ''
        + ''
          ${tools.python}/bin/python3 -B ${./ordinary/prepare.py} ${tools.bash}/bin/bash
        ''
      ))
      // {
        tools =
          environment.tools
          ++ [ tools.python ]
          ++ lib.optionals (final.patches != [ ]) [
            tools.coreutils
            tools.patch
          ];
      }
    )
    (lib.optional (pythonEnabled && final.sourceLayout.pythonFileDescriptorCheck) (
      command "python-fd-compatibility" ''
        test "$(grep -Fxc '    if (!_PyVerify_fd(fd))' python/types.c)" = 1
        sed -i 's/if (!_PyVerify_fd(fd))/if (fd < 0)/' python/types.c
      ''
    ))
    (lib.optional (pythonEnabled && final.sourceLayout.pythonTypeCheckConditions) (
      command "python-type-check-conditions" ''
        # Python 3.11's type checks do not supply parentheses around the if condition.
        test "$(grep -Fc 'else if PyUnicode_Check (ret) {' python/libxml.c)" = 2
        sed -i 's/else if PyUnicode_Check (ret) {/else if (PyUnicode_Check(ret)) {/' python/libxml.c
        type_checks='if (Py(Float|Long|Bool|Bytes|Unicode|List)_Check)[[:space:]]*\(obj\) \{'
        test "$(grep -Ec "$type_checks" python/types.c)" = 6
        sed -Ei "s/$type_checks/if (\1(obj)) {/" python/types.c
      ''
    ))
    (lib.optional (final.icu != null && final.sourceLayout.icuConfigLinkFlags) (
      command "icu-link-flags" ''
        # These configure scripts use icu-config's rpath flags through old libtool.
        # Use the ICU provider's pkg-config link flags and let finalization set RPATH.
        icu_assignment='^\([[:space:]]*\)ICU_LIBS=`.* --ldflags`$'
        test "$(grep -c "$icu_assignment" configure)" = 1
        ${tools.pkg-config}/bin/pkg-config --exists icu-i18n
        sed -i "s|$icu_assignment|\1ICU_LIBS=\"\$(${tools.pkg-config}/bin/pkg-config --libs icu-i18n)\"|" configure
      ''
    ))
    (lib.optional (final.icu != null && final.sourceLayout.icuTrueArgument != null) (
      command "icu-boolean-compatibility" (
        # ICU no longer exports the TRUE macro used by these converters.
        if final.sourceLayout.icuTrueArgument == "with-error" then
          ''
            test "$(grep -Fc '0, TRUE, &err);' encoding.c)" = 2
            sed -i 's/0, TRUE, \&err);/0, 1, \&err);/' encoding.c
          ''
        else if final.sourceLayout.icuTrueArgument == "standalone" then
          ''
            test "$(grep -c '^[[:space:]]*TRUE);$' encoding.c)" = 1
            sed -i '/^[[:space:]]*TRUE);$/s/TRUE/1/' encoding.c
          ''
        else
          throw "Unsupported ICU TRUE argument layout for libxml2 ${final.version}"
      )
    ))
    (command "configure" ''
      export CONFIG_SHELL=${tools.bash}/bin/bash SHELL=${tools.bash}/bin/bash
      export lt_cv_deplibs_check_method=pass_all
      ${lib.optionalString pythonEnabled "export PYTHON=${final.bindingPython}/bin/python3\n"}./configure --prefix="$out" ${lib.escapeShellArgs final.configureFlags}
    '')
    (command "build" (
      "${make} libxml2.la xmllint xmlcatalog"
      + lib.optionalString pythonEnabled (
        "\n"
        + ''
          ${make} -C python${pythonMakeFlags}
        ''
      )
    ))
    (command "install" ''
      # The root install target in 2.10 also generates testapi.c. Enter the
      # generated recursive installer directly; retain all installed directories.
      # Noninstalled programs/libraries are test/example targets, restored for U.
      ${make} noinst_PROGRAMS= noinst_LTLIBRARIES= install-recursive${pythonMakeFlags}
      ${lib.optionalString pythonEnabled ''
        test -f "$out/${pythonLayout}/libxml2.py"
        test -f "$out/${pythonLayout}/libxml2mod.so"
      ''}mkdir -p "$out/nix-support"
      cp "$TVP_SOURCE_ROOT/source-date-epoch" "$out/nix-support/source-date-epoch"
    '')
    (
      (command "save-build-tree" ''
        ${tools.python}/bin/python3 -B ${../../../lib/build-checkpoint.py} "$TVP_SOURCE_ROOT" "$out/${checkpoint}"
      '')
      // {
        tools = environment.tools ++ [ tools.python ];
      }
    )
  ];
  upstreamPlan = artifact: [
    (steps.restoreCheckpoint {
      name = "libxml2.restore-build-tree";
      checkpoint = "${artifact}/${checkpoint}";
    })
    {
      name = "libxml2.bind-configured-header";
      tools = [ tools.coreutils ];
      run = ''
        mkdir -p "$out/include/libxml2/libxml" "$out/nix-support"
        cp -- ${artifact}/include/libxml2/libxml/xmlversion.h "$out/include/libxml2/libxml/xmlversion.h"
      '';
    }
  ];
  upstreamCheck =
    (command "check" ''
      ${tools.python}/bin/python3 -B ${./ordinary/capture.py} "$out/nix-support/upstream-raw" \
        ${tools.gnumake}/bin/make -j"$NIX_BUILD_CORES" SHELL=${tools.bash}/bin/bash \
        ${lib.escapeShellArg "CHECKER=${tools.python}/bin/python3 -B ${./ordinary/capture-command.py}"} check
      cat "$out/nix-support/upstream-raw/stdout"
      # The shared raw wrapper records the real make outcome as well. The
      # original signed exit remains byte-for-byte in the capture's exit.json.
      ${tools.python}/bin/python3 -c 'import json,sys; n=json.load(open(sys.argv[1]))["exit"]; sys.exit(n if n >= 0 else 128 - n)' "$out/nix-support/upstream-raw/exit.json"
    '')
    // {
      enabled = final.doCheck;
      tools = environment.tools ++ [ tools.python ];
    };
  upstreamProfile = "source-bound-capture";
  plan =
    final.productionPlan
    ++ [
      (steps.split "libxml2.finalize")
      (outputs.copyArtifacts { })
      {
        name = "libxml2.drop-build-tree";
        tools = [ tools.coreutils ];
        run = ''rm -rf -- "$out/${checkpoint}"'';
      }
      {
        name = "libxml2.relocate";
        tools = [
          tools.python
          tools.binutils
          tools.patchelf
        ];
        run = ''
          mkdir finalize-helper
          cp ${./ordinary/finalize.py} finalize-helper/finalize.py
          cp ${./ordinary/elf.py} finalize-helper/elf.py
          ${tools.python}/bin/python3 -B finalize-helper/finalize.py "$out" "$TVP_ARTIFACT_ROOT" ${tools.binutils}/bin/readelf ${tools.patchelf}/bin/patchelf
        '';
      }
      {
        name = "libxml2.repair-static-pkg-config";
        enabled = final.installedInterface.repairPrivateLzma or false;
        tools = [
          tools.grep
          tools.sed
        ];
        run = ''
          pc="$out/lib/pkgconfig/libxml-2.0.pc"
          test "$(grep -c '^Libs\.private:' "$pc")" = 1
          test "$(grep -c '^Libs\.private:.*[[:space:]]-llzma\([[:space:]]\|$\)' "$pc" || true)" = 0
          lzma_libs="$(sed -n 's/^LZMA_LIBS = //p' "$TVP_ARTIFACT_ROOT/${checkpoint}/source/Makefile")"
          test "$lzma_libs" = ${lib.escapeShellArg "-L${lib.getDev final.liblzma}/lib -llzma"}
          sed -i "/^Libs\\.private:/s|$| $lzma_libs|" "$pc"
        '';
      }
      {
        name = "libxml2.repair-static-icu-pkg-config";
        enabled = (final.installedInterface.repairPrivateIcu or false) && final.icu != null;
        tools = [
          tools.grep
          tools.sed
          tools.pkg-config
        ];
        run = ''
          pc="$out/lib/pkgconfig/libxml-2.0.pc"
          test "$(grep -c '^Libs\.private:' "$pc")" = 1
          test "$(grep -c '^Libs\.private:.*[[:space:]]-licu' "$pc" || true)" = 0
          test "$(grep -c '^Requires\.private:' "$pc" || true)" = 0
          test "$(grep -c '^Requires:' "$pc")" = 1
          export PKG_CONFIG_LIBDIR=${lib.getDev final.icu}/lib/pkgconfig:${lib.getDev final.icu}/share/pkgconfig
          export PKG_CONFIG_PATH=
          icu_libs="$(sed -n 's/^LDFLAGS = *//p' "$TVP_ARTIFACT_ROOT/${checkpoint}/source/Makefile")"
          test "$icu_libs" = "$(${tools.pkg-config}/bin/pkg-config --libs icu-i18n)"
          # ICU 79 makes Common/Data private requirements. Let its metadata
          # provide their complete static closure rather than copying shared flags.
          sed -i '/^Requires:/aRequires.private: icu-i18n' "$pc"
        '';
      }
    ]
    ++ lib.optional (final.icu != null && !(final.installedInterface.repairPrivateIcu or false)) {
      name = "libxml2.complete-static-icu-pkg-config";
      tools = [
        tools.grep
        tools.sed
        tools.pkg-config
        tools.python
      ];
      run = ''
        pc="$out/lib/pkgconfig/libxml-2.0.pc"
        test "$(grep -c '^Libs\.private:' "$pc")" = 1
        test "$(grep -c '^Requires\.private:' "$pc" || true)" = 0
        test "$(grep -c '^Requires:' "$pc")" = 1
        export PKG_CONFIG_LIBDIR=${lib.getDev final.icu}/lib/pkgconfig:${lib.getDev final.icu}/share/pkgconfig
        export PKG_CONFIG_PATH=
        icu_libs="$(sed -n 's/^ICU_LIBS = *//p' "$TVP_ARTIFACT_ROOT/${checkpoint}/source/Makefile")"
        test -n "$icu_libs"
        test "$icu_libs" = "$(${tools.pkg-config}/bin/pkg-config --libs icu-i18n)"
        # 2.9 records ICU's shared flags. Its provider owns the complete static
        # closure, including Common/Data after ICU 79 made them private inputs.
        ${tools.python}/bin/python3 -B - "$pc" "$icu_libs" <<'PY'
        from pathlib import Path
        import sys

        path = Path(sys.argv[1])
        prefix = "Libs.private: " + sys.argv[2]
        lines = path.read_text().splitlines()
        matches = [index for index, line in enumerate(lines) if line.startswith(prefix)]
        assert len(matches) == 1, "Expected the captured ICU flags in Libs.private"
        index = matches[0]
        lines[index] = "Libs.private:" + lines[index][len(prefix):]
        assert "-licu" not in lines[index], "Unexpected remaining ICU link flags"
        index = lines.index("Requires:")
        lines.insert(index + 1, "Requires.private: icu-i18n")
        path.write_text("\n".join(lines) + "\n")
        PY
      '';
    }
    ++ [
      (outputs.shebangs {
        paths = [ "bin/xml2-config" ];
        names = [
          "sh"
          "bash"
        ];
        interpreter = "${final.runtime.shell}/bin/bash";
      })
      (outputs.strip {
        paths = elfPaths;
        flags = [
          "-S"
          "-p"
        ];
        elfKinds = [ "runtime" ];
      })
      (outputs.stripArchives { paths = [ "lib/libxml2.a" ]; })
      (outputs.rpaths {
        base = final.base;
        paths = elfPaths;
        libraries = final.runtime.libraries;
        elfKinds = [ "runtime" ];
      })
      (outputs.development { libraries = final.runtime.libraries; })

      (outputs.checkPaths {
        paths = elfPaths;
        elfKinds = [ "runtime" ];
      })
    ];
  tvp.features = {
    inherit (final) doCheck;
    libraryAbi = final.installedInterface.sonameMajor;
    xpath = true;
    lzma = true;
    shared = true;
    static = true;
    python = pythonEnabled;
    icu = final.icu != null;
    iconv = true;
    http = true;
  };
  meta = {
    description = "XML parsing library for C";
    homepage = "https://gitlab.gnome.org/GNOME/libxml2";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
  };
}
