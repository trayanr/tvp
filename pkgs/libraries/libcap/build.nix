{
  tvp,
  lib,
  base,
  src,
  version,
  gperf,
  go,
  libpam,
  patches ? [ ],
  dynamicTools ? true,
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  make = lib.concatStringsSep " " [
    ''LDFLAGS="''${LDFLAGS:+$LDFLAGS }-Wl,-rpath,$out/lib"''
    ''${tools.gnumake}/bin/make -j"$NIX_BUILD_CORES" SHELL=${tools.bash}/bin/bash''
    ''prefix="$out" lib=lib sbin=bin CC=${tools.gcc}/bin/gcc''
    "SHARED=yes PTHREADS=yes DYNAMIC=${if final.dynamicTools then "yes" else "no"}"
    "USE_GPERF=yes PAM_CAP=yes FORCELINKPAM=yes RAISE_SETFCAP=no RAISE_GO_FILECAP=no"
    ''CAPSH_SHELL='-DSHELL=\"${final.runtime.shell}/bin/bash\"' ''
  ];
  installedPaths = [ "bin" "lib" ];
  goModules = "share/gocode/src/kernel.org/pub/linux/libs/security/libcap";
in
{
  pname = "libcap";
  inherit
    base
    src
    version
    gperf
    go
    libpam
    patches
    dynamicTools
    ;
  inherit (tools) bash coreutils;
  buildFeatures = {
    shared = true;
    static = true;
    pthreads = true;
    gperf = true;
    pam = true;
    go = true;
    inherit (final) dynamicTools;
  };
  installedInterface = {
    pkgConfig = true;
    manPages = true;
  };
  tvp.features = final.buildFeatures // final.installedInterface;
  environment = {
    tools = with tools; [
      binutils
      diffutils
      findutils
      gnumake
      gnutar
      grep
      patch
      sed
      xz
      final.gperf
      final.go
    ];
    libraries = final.runtime.libraries;
  };
  runtime = {
    libraries = [ final.libpam ];
    shell = tools.bash;
  };
  plan = steps.sequence [
    (steps.unpack {
      src = final.src;
      compression = "xz";
    })
    (command "libcap.validate-source" ''
      grep -Fx 'VERSION=${lib.versions.major final.version}' Make.Rules
      grep -Fx 'MINOR=${lib.versions.minor final.version}' Make.Rules
    '')
    (steps.shebangs {
      name = "libcap.prepare-scripts";
      paths = [ "go/cgo-required.sh" "progs/mkcapshdoc.sh" ];
      names = [ "bash" ];
      interpreter = "${tools.bash}/bin/bash";
    })
    (command "libcap.build-native" ''
      ${make} GOLANG=no -C libcap all
      ${make} GOLANG=no -C progs all
      ${make} GOLANG=no -C pam_cap pam_cap.so
    '')
    (command "libcap.build-captree" ''
      # Building captree directly requires both bundled modules before Go runs.
      ${lib.concatMapStringsSep "\n" (
        file: "${tools.patch}/bin/patch --batch --fuzz=0 -p1 < ${file}"
      ) final.patches}
      export GOENV=off GOWORK=off GOPROXY=off GOSUMDB=off GOTOOLCHAIN=local
      export GOCACHE="$PWD/.go-cache" GOMODCACHE="$PWD/.go-mod-cache"
      export GOFLAGS="-trimpath -p=$NIX_BUILD_CORES"
      ${make} GOLANG=yes GO=${final.go}/bin/go -C go captree
    '')
    (command "libcap.install" ''
      # Use a staging root so the upstream library install skips ldconfig.
      stage="$PWD/install-root"
      ${make} GOLANG=no DESTDIR="$stage" -C libcap install
      ${make} GOLANG=no DESTDIR="$stage" -C progs install
      ${make} GOLANG=no DESTDIR="$stage" -C doc install
      mkdir -p "$out"
      cp -a "$stage$out/." "$out/"

      install -Dm755 pam_cap/pam_cap.so "$out/lib/security/pam_cap.so"
      install -Dm644 pam_cap/capability.conf "$out/etc/security/capability.conf"
      install -Dm755 go/captree "$out/bin/captree"
      install -Dm644 License "$out/share/licenses/libcap/License"
      install -Dm644 pam_cap/License "$out/share/licenses/libcap/pam_cap-LICENSE"

      # Use the pristine module sources, including cgo sources and licenses.
      mkdir -p "$out/${goModules}" "$out/nix-support"
      tar -xJf ${final.src} -C "$out/${goModules}" --strip-components=1 -- \
        libcap-${final.version}/cap libcap-${final.version}/psx
      cp "$TVP_SOURCE_ROOT/source-date-epoch" "$out/nix-support/source-date-epoch"
    '')
    (steps.split "libcap.finalize")
    (outputs.copyArtifacts { })
    (outputs.relocateText { paths = [ "lib/pkgconfig" ]; })
    (outputs.strip { paths = installedPaths; })
    (outputs.stripArchives { paths = [ "lib" ]; })
    (outputs.rpaths {
      paths = installedPaths;
      libraries = final.runtime.libraries;
    })
    (outputs.development { libraries = [ ]; })
    (outputs.checkSymlinks {
      paths = [ "lib/libcap.so" "lib/libcap.so.2" "lib/libpsx.so" "lib/libpsx.so.2" ];
    })
    (outputs.checkPaths { paths = installedPaths; })
  ];
  meta = {
    description = "Linux POSIX capabilities and process-wide system call libraries";
    homepage = "https://sites.google.com/site/fullycapable/";
    license = with lib.licenses; [ bsd3 gpl2Only lgpl2Plus ];
    platforms = [ "x86_64-linux" ];
  };
}
