# Deliberate native UTF-8 interpreter profile for the source Haskell ladder.
{
  tvp,
  lib,
  base,
  src,
  version,
  bison,
  patches ? [ ],
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  make = ''${tools.gnumake}/bin/make -j"$NIX_BUILD_CORES" SHELL=${tools.bash}/bin/bash STRIP=:'';
in
{
  pname = "hugs-bootstrap";
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    bison
    patches
    ;
  inherit (tools) bash coreutils;
  editableFeatures = [ "packages" ];
  buildFeatures = {
    profile = "compiler-bootstrap";
    ffi = true;
    characterEncoding = "utf8";
    patternGuards = true;
    packages = [
      "hugsbase"
      "base"
      "haskell98"
      "Cabal"
      "haskell-src"
      "QuickCheck"
      "mtl"
      "fgl"
      "HaXml"
      "parsec"
      "network"
      "HUnit"
      "unix"
      "time"
      "stm"
      "xhtml"
    ];
  };
  environment = {
    tools = [
      final.bison
      tools.gnumake
      tools.sed
      tools.grep
      tools.gawk
      tools.findutils
      tools.diffutils
      tools.python
      tools.perl
    ];
    libraries = [ ];
  };
  runtime = {
    # ffihugs compiles shared modules after installation, using this exact
    # base driver (with its owned headers, linker and runtime), not host cc.
    compiler = tools.gcc;
    libraries = [ ];
  };
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "gzip";
    })
    {
      name = "hugs-bootstrap.patch";
      cwd = "source";
      tools = [ tools.patch ];
      run = lib.concatMapStringsSep "\n" (
        p: "${tools.patch}/bin/patch --batch --fuzz=0 -p0 < ${p}"
      ) final.patches;
    }
    (steps.prepareAutotools { name = "hugs-bootstrap.prepare-autotools"; })
    (command "hugs-bootstrap.prepare" ''
      ${tools.python}/bin/python3 -B ${./prepare.py} . ${tools.coreutils} ${lib.escapeShellArg (lib.concatStringsSep " " (builtins.tail final.buildFeatures.packages))} ${final.runtime.compiler}
      (cd src; ${final.bison}/bin/bison -y -o parser.c parser.y)
    '')
    (steps.shebangs {
      name = "hugs-bootstrap.source-shells";
      paths = [
        "install-sh"
        "libraries/tools"
        "packages"
        "cpphs"
        "hsc2hs"
      ];
      names = [ "sh" ];
      interpreter = "${tools.bash}/bin/bash";
    })
    (command "hugs-bootstrap.configure" ''
      trap 'result=$?; if test "$result" -ne 0; then
        for log in config.log libraries/config.log; do
          if test -f "$log"; then cat "$log" >&2; fi
        done
      fi; exit "$result"' EXIT
      export CONFIG_SHELL=${tools.bash}/bin/bash SHELL=${tools.bash}/bin/bash
      export CC="${final.runtime.compiler}/bin/gcc -std=gnu89 -fcommon -fpermissive"
      # Autoconf's C-header probes require the ordinary C preprocessor.
      # libraries/configure separately selects CPP_TRADITIONAL for Haskell.
      export CPP="$CC -E"
      export CFLAGS=-O0
      export YACC="${final.bison}/bin/bison -y"
      ./configure --prefix="$out" --enable-ffi --enable-char-encoding=utf8 --enable-timer --enable-path-canonicalization
    '')
    (command "hugs-bootstrap.build" ''
      export CC="${final.runtime.compiler}/bin/gcc -std=gnu89 -fcommon -fpermissive"
      export SOURCE_DATE_EPOCH=$(cat "$TVP_SOURCE_ROOT/source-date-epoch")
      ${make} all
    '')
    (command "hugs-bootstrap.install" ''
      export CC="${final.runtime.compiler}/bin/gcc -std=gnu89 -fcommon -fpermissive"
      export SOURCE_DATE_EPOCH=$(cat "$TVP_SOURCE_ROOT/source-date-epoch")
      ${make} install
      for package in ${lib.escapeShellArgs final.buildFeatures.packages}; do
        test -d "$out/lib/hugs/packages/$package"
        test -n "$(find "$out/lib/hugs/packages/$package" -type f -name '*.hs' -print -quit)"
      done
      install -d "$out/share/doc/hugs-bootstrap/users-guide-source"
      cp docs/users_guide/*.xml docs/users_guide/*.css "$out/share/doc/hugs-bootstrap/users-guide-source/"
      install -Dm644 License "$out/share/licenses/hugs-bootstrap/License"
      install -Dm644 ${./patches/LICENSE} "$out/share/licenses/hugs-bootstrap/patches-BSD3"
    '')
    (steps.split "hugs-bootstrap.finalize")
    (outputs.copyArtifacts { })
    {
      name = "hugs-bootstrap.relocate";
      tools = [ tools.python ];
      run = ''${tools.python}/bin/python3 -B ${../../build-tools/owned-split-output.py} "$out" "$TVP_ARTIFACT_ROOT" '{}' ${../../../lib/installed-tree.py}'';
    }
    (outputs.shebangs {
      paths = [ "bin" ];
      names = [ "sh" ];
      interpreter = "${tools.bash}/bin/bash";
    })
    (outputs.strip {
      paths = [
        "bin"
        "lib"
      ];
    })
    (outputs.rpaths {
      paths = [
        "bin"
        "lib"
      ];
      libraries = final.runtime.libraries;
    })
    (outputs.checkPaths {
      paths = [
        "bin"
        "lib"
      ];
    })
  ];
  meta = {
    description = "C-built Hugs interpreter for the source Haskell compiler bootstrap";
    homepage = "https://www.haskell.org/hugs/";
    license = lib.licenses.bsd3;
    platforms = [ "x86_64-linux" ];
    mainProgram = "runhugs";
  };
}
