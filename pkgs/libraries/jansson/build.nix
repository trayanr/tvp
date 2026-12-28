{
  tvp,
  lib,
  base,
  src,
  version,
  static ? true,
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  staticFlag = if final.buildFeatures.static then "--enable-static" else "--disable-static";
  make = ''${tools.gnumake}/bin/make -j"$NIX_BUILD_CORES" SHELL=${tools.bash}/bin/bash SUBDIRS="src ."'';
in
{
  pname = "jansson";
  inherit base src version;
  inherit (tools) bash coreutils;
  environment.tools = [
    tools.gnumake
    tools.sed
    tools.grep
    tools.gawk
    tools.diffutils
    tools.findutils
  ];
  runtime.libraries = [ ];
  editableFeatures = [ "static" ];
  buildFeatures = {
    shared = true;
    inherit static;
    urandom = true;
    dtoa = true;
  };
  tvp.features = final.buildFeatures;
  installedInterface = {
    pkgConfig = true;
    documentationSources = true;
  };
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "gzip";
    })
    (steps.prepareAutotools { name = "jansson.prepare"; })
    (command "jansson.configure" ''
      export CONFIG_SHELL=${tools.bash}/bin/bash
      ./configure --prefix="$out" --libdir="$out/lib" \
        --enable-shared ${staticFlag} --enable-urandom --enable-dtoa --disable-windows-cryptoapi
    '')
    (command "jansson.build" make)
    (command "jansson.install" ''
      ${make} install
      docs="$out/share/doc/jansson"
      mkdir -p "$docs/source/ext" "$docs/examples"
      cp LICENSE CHANGES README.rst "$docs/"
      cp doc/*.rst doc/conf.py doc/github_commits.c "$docs/source/"
      cp doc/ext/refcounting.py "$docs/source/ext/"
      cp examples/README.rst examples/simple_parse.c "$docs/examples/"
    '')
    (steps.split "jansson.finalize")
    (outputs.copyArtifacts { })
    (outputs.relocateText {
      paths = [
        "lib/libjansson.la"
        "lib/pkgconfig/jansson.pc"
      ];
    })
    (outputs.strip { paths = [ "lib" ]; })
    (outputs.rpaths {
      paths = [ "lib" ];
      libraries = final.runtime.libraries;
    })
    (outputs.checkSymlinks {
      paths = [
        "lib/libjansson.so"
        "lib/libjansson.so.4"
      ];
    })
    (outputs.checkPaths { paths = [ "lib" ]; })
  ];
  meta = {
    description = "C library for encoding, decoding and manipulating JSON";
    homepage = "https://digip.org/jansson/";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
  };
}
