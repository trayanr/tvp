{
  package,
  lib,
  context,
}:

let
  major = lib.toInt (lib.versions.major package.version);
  minor = lib.toInt (lib.versions.minor package.version);
  patch = lib.toInt (builtins.elemAt (lib.versions.splitVersion package.version ++ [ "0" ]) 2);
  # Kbuild bounds the patch level in LINUX_VERSION_CODE at 255.
  versionCode = toString (major * 65536 + minor * 256 + lib.min 255 patch);
in
context.mkSuite {
  inherit package;
  libraries = [ package ];
  tools = package.specification.environment.tools;
  tests = {
    customization = {
      script = "echo customization";
      expected = import ./current-customization.nix { inherit package; };
    };
    steps-replacement = {
      script =
        let
          control = package.editSteps (_: [
            {
              name = "contract.probe";
              run = ''mkdir -p "$out"; printf '%s\n' 'edited plan executed' > "$out/marker"'';
            }
          ]);
        in
        "cat ${control}/marker";
      expected = "edited plan executed";
    };
    version = {
      script = ''test "$(awk '/^#define LINUX_VERSION_CODE / {print $3}' ${package}/include/linux/version.h)" = ${versionCode}; echo ${package.version}'';
      expected = package.version;
    };
    compile = {
      script = ''
        cc -I${package}/include -DTVP_EXPECTED_VERSION_CODE=${versionCode} ${./fixtures/api.c} -H -o api 2> headers.log
        trace=$(cat headers.log)
        case "$trace" in *${package}/include/linux/version.h*) ;; *) exit 1 ;; esac
        ./api
      '';
      expected = "ok";
    };
    payload = {
      script = ''
        test -z "$(find ${package}/include -type f ! -name '*.h' -print)"
        test -z "$(find ${package}/include -type l -print)"
        for abi in 32 64 x32; do
          test -s "${package}/include/asm/unistd_$abi.h"
        done
        test ! -e ${package}/include/linux/sched/signal.h
        test ! -e ${package}/scripts
        test -f ${package}/share/licenses/linux-headers/COPYING
        echo UAPI
      '';
      expected = "UAPI";
    };
  };
}
