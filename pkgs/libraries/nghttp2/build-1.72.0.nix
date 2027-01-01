{
  tvp,
  lib,
  base,
  src,
  version,
  jansson,
  openssl,
  hpackTools ? true,
  doCheck ? true,
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  hpackLibraries = lib.optionals final.buildFeatures.hpackTools [
    final.jansson
    final.openssl
  ];
  makeProduction = steps.makeInDirectories {
    inherit (tools) gnumake bash;
    directories =
      [ "lib" ]
      ++ lib.optionals final.buildFeatures.hpackTools [
        "third-party"
        "src"
      ]
      ++ [
        "doc"
        "."
      ];
    afterTarget."." = "SUBDIRS=.";
  };
  checkpoint = "nix-support/nghttp2-build-tree";
  elfDirectories = [ "lib" ] ++ lib.optional final.buildFeatures.hpackTools "bin";
in
{
  pname = "nghttp2";
  inherit
    base
    src
    version
    jansson
    openssl
    doCheck
    ;
  inherit (tools) bash coreutils;
  editableFeatures = [ "hpackTools" ];
  buildFeatures = {
    inherit hpackTools;
    shared = true;
    static = true;
  };
  installedInterface.pkgConfig = true;
  tvp.features = final.buildFeatures // final.installedInterface // {
    inherit (final) doCheck;
    libOnly = !final.buildFeatures.hpackTools;
  };
  environment = {
    tools = with tools; [
      gnumake
      sed
      grep
      gawk
      diffutils
      findutils
      pkg-config
    ];
    libraries = hpackLibraries;
  };
  runtime.libraries = hpackLibraries;
  plan = steps.sequence [
    (steps.unpack { src = final.src; })
    (steps.prepareAutotools { name = "nghttp2.prepare"; })
    (command "nghttp2.configure" ''
      export CONFIG_SHELL=${tools.bash}/bin/bash SHELL=${tools.bash}/bin/bash
      ./configure --prefix="$out" --libdir="$out/lib" --enable-shared --enable-static \
        ${
          if final.buildFeatures.hpackTools then
            "--disable-app --disable-examples --enable-hpack-tools --with-jansson --with-openssl"
          else
            "--enable-lib-only"
        }
    '')
    (command "nghttp2.build" (makeProduction "all"))
    (command "nghttp2.install" ''
      ${makeProduction "install"}
      mkdir -p "$out/nix-support"
      cp "$TVP_SOURCE_ROOT/source-date-epoch" "$out/nix-support/source-date-epoch"
    '')
    (
      (command "nghttp2.save-build-tree" ''
        ${tools.python}/bin/python3 -B ${../../../lib/build-checkpoint.py} "$TVP_SOURCE_ROOT" "$out/${checkpoint}"
      '')
      // {
        tools = [ tools.python ];
      }
    )
    (steps.split "nghttp2.finalize")
    (outputs.copyArtifacts { })
    {
      name = "nghttp2.drop-build-tree";
      tools = [ tools.coreutils ];
      run = ''${tools.coreutils}/bin/rm -rf -- "$out/${checkpoint}"'';
    }
    (outputs.relocateText {
      paths = [
        "lib/pkgconfig/libnghttp2.pc"
        "lib/libnghttp2.la"
      ];
    })
    (outputs.strip { paths = elfDirectories; })
    (outputs.stripArchives { paths = [ "lib" ]; })
    (outputs.rpaths {
      paths = elfDirectories;
      libraries = final.runtime.libraries;
    })
    (outputs.development { libraries = [ ]; })
    (outputs.checkSymlinks {
      paths = [
        "lib/libnghttp2.so"
        "lib/libnghttp2.so.14"
      ];
    })
    (outputs.checkPaths { paths = elfDirectories; })
  ];
  upstreamPlan = artifact: [
    (steps.restoreCheckpoint {
      name = "nghttp2.restore-build-tree";
      checkpoint = "${artifact}/${checkpoint}";
    })
  ];
  upstreamCheck =
    (command "nghttp2.check" ''
      ${tools.gnumake}/bin/make -j"$NIX_BUILD_CORES" SHELL=${tools.bash}/bin/bash check
    '')
    // { enabled = final.doCheck; };
  meta = {
    description = "HTTP/2 C library with HPACK compression";
    homepage = "https://nghttp2.org/";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
  };
}
