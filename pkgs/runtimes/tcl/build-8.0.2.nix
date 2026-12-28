# Complete Tcl8.0.2 procedure; construction callers are explicitly retained.
{
  tvp,
  lib,
  base,
  src,
  version,
  buildFeatures ? { },
  sourceLayout ? { },
  installedInterface ? { },
  patches ? [ ],
}:
final:
let
  context = tvp.builder.forBase final.base;
  inherit (context) steps outputs tools;
  command =
    name:
    steps.command {
      environment = final.environment;
      cwd = "source/unix";
    } "tcl.${name}";
  make = ''${tools.gnumake}/bin/make -j"$NIX_BUILD_CORES" SHELL=${final.bash}/bin/bash'';
in
{
  pname = "tcl";
  inherit
    base
    src
    version
    patches
    ;
  inherit (tools) bash coreutils;
  editableFeatures = [
    "cStandard"
    "makeOverridesCFlags"
  ];
  buildFeatures = {
    cStandard = "gnu89";
    # These generated Makefiles replace the CFLAGS selected by configure.
    makeOverridesCFlags = lib.versionOlder final.version "8.3.4";
  }
  // buildFeatures;
  sourceLayout = {
    stripComponents = 1;
  }
  // sourceLayout;
  installedInterface = {
    reportedVersion = final.version;
    pkgConfigVersion = final.version;
  }
  // installedInterface;
  artifactName = "${final.pname}-${final.version}";
  environment = {
    tools = [
      tools.pkg-config
      tools.gnumake
      tools.sed
      tools.grep
      tools.gawk
      tools.diffutils
      tools.findutils
      tools.python
    ];
    libraries = [ ];
  };
  runtime = {
    shell = final.bash;
    loader = "${final.base.compiler.libc}/lib/ld-linux-x86-64.so.2";
    libraries = [ ];
  };
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "gzip";
      inherit (final.sourceLayout) stripComponents;
    })
    {
      name = "tcl.patch";
      enabled = final.patches != [ ];
      cwd = "source";
      tools = [ tools.patch ];
      run = lib.concatMapStringsSep "\n" (
        p: "${tools.patch}/bin/patch --batch --fuzz=0 -p1 < ${p}"
      ) final.patches;
    }
    (steps.prepareAutotools {
      name = "tcl.prepare";
      cwd = "source/unix";
    })
    (steps.shebangs {
      name = "tcl.package-shells";
      paths = [
        "unix"
      ];
      names = [
        "sh"
        "bash"
      ];
      interpreter = "${final.bash}/bin/bash";
    })
    (command "configure" ''
      export CONFIG_SHELL=${final.bash}/bin/bash SHELL=${final.bash}/bin/bash
      export CFLAGS="-g -O2 ${
        lib.optionalString (final.buildFeatures.cStandard != null) "-std=${final.buildFeatures.cStandard}"
      }"
      ${final.bash}/bin/bash ./configure --prefix="$out"${
        lib.optionalString
          (final.buildFeatures.makeOverridesCFlags && final.buildFeatures.cStandard != null)
          ''

            grep -Eq '^CFLAGS[[:space:]]*=' Makefile
            printf '\nCFLAGS += %s\n' "-std=${final.buildFeatures.cStandard}" >> Makefile
          ''
      }
    '')
    (command "build" "${make}")
    (command "install" ''
      export LD_LIBRARY_PATH="$PWD"${lib.optionalString final.buildFeatures.makeOverridesCFlags ''

        # Historical install targets create children with plain mkdir.
        mkdir -p "$out"/{bin,lib,include,man}
      ''}
      ${make} install
      mkdir -p "$out/nix-support"
      ln -s "$(basename "$out"/bin/tclsh*)" "$out/bin/tclsh"
      chmod -R u+w "$out"
    '')
    (steps.split "tcl.finalize")
    (outputs.copyArtifacts { })
    {
      name = "tcl.relocate-prefix";
      tools = [ tools.python ];
      run = ''${tools.python}/bin/python3 -B ${./relocate.py} "$out"'';
    }
    (outputs.shebangs {
      paths = [
        "bin"
        "lib"
      ];
      names = [
        "sh"
        "bash"
      ];
      interpreter = "${final.runtime.shell}/bin/bash";
    })
    (outputs.interpreters {
      paths = [ "bin" ];
      loader = final.runtime.loader;
    })
    (outputs.strip {
      paths = [
        "bin"
        "lib"
      ];
      elfKinds = [ "runtime" ];
    })
    (outputs.stripArchives {
      paths = [ "lib" ];
    })
    (outputs.rpaths {
      libraries = final.runtime.libraries;
      dlopenDirectories = final.runtime.dlopenDirectories or [ ];
      paths = [
        "bin"
        "lib"
      ];
      elfKinds = [ "runtime" ];
    })
    (outputs.development {
      libraries = [ ];
    })
    (outputs.checkPaths {
      paths = [
        "bin"
        "lib"
      ];
      elfKinds = [ "runtime" ];
    })
  ];
  tvp.reportedVersion = final.installedInterface.reportedVersion;
  tvp.features = {

    are = lib.versionAtLeast final.version "8.1";
    pkgConfig = lib.versionAtLeast final.version "8.5.16";
    zipfsImage = false;
    bundledPackages = false;
  };
  meta = {
    description = "Tool Command Language interpreter";
    homepage = "https://www.tcl-lang.org/";
    license = lib.licenses.tcltk;
    platforms = [ "x86_64-linux" ];
  };
}
