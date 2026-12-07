{
  package,
  lib,
  context,
}:
let
  s = package.specification;
  providers = package.specification.base.tools // {
    bash = package.specification.base.shell;
    coreutils = package.specification.base.coreutils;
    binutils = package.specification.base.compiler.bintools;
  };
in
if !package.specification.testsEnabled then
  { }
else
  context.mkSuite {
    inherit package;
    tools = [
      providers.coreutils
      providers.sed
      providers.grep
    ]
    ++ [ package.specification.jdk ];
    tests = {
      version = {
        script = "sed -n 's/^Pkg.Revision=//p' ${package}/${package.tvp.android.componentPath}/source.properties";
        expected = package.version;
      };
      cli = {
        script = ''export ANDROID_USER_HOME="$TMPDIR/android-user"; android --no-metrics --help > help.txt; grep -q 'sdk' help.txt; printf cli-ok'';
        expected = "cli-ok";
      };
      interfaces = {
        script = ''
          component=${package}/${package.tvp.android.componentPath}
          mkdir home
          env -i HOME="$PWD/home" ANDROID_USER_HOME="$PWD/home/android" PATH=/no-host-tools \
            "$component/bin/sdkmanager" --version > sdk-version
          grep -Fx ${
            lib.escapeShellArg (
              if s.installedInterface.sdkmanagerCli then
                "${s.androidCli.version} (Android CLI)"
              else
                package.version
            )
          } sdk-version >&2
          env -i HOME="$PWD/home" ANDROID_USER_HOME="$PWD/home/android" PATH=/no-host-tools \
            "$component/bin/lint" --version > lint-version
          grep -E '^lint: version [0-9]' lint-version >&2
          env -i HOME="$PWD/home" ANDROID_USER_HOME="$PWD/home/android" PATH=/no-host-tools \
            "$component/bin/d8" --version > d8-version
          grep -E '^D8 [0-9]' d8-version >&2
          printf interfaces-ok
        '';
        expected = "interfaces-ok";
      };
      payload = {
        tools = [ providers.python ];
        script = ''
          ${providers.python}/bin/python3 -B ${./payload.py} ${s.src} \
            ${package.artifact}/${package.tvp.android.componentPath} \
            ${package}/${package.tvp.android.componentPath} ${s.androidCli} ${package.version} ${package}
        '';
        expected = "payload-preserved";
      };
    }
    // lib.optionalAttrs s.installedInterface.sdkmanagerNoDowngrade {
      compatibility = {
        script = ''
          mkdir home
          cat > cli-fixture <<'SH'
          #!${providers.bash}/bin/bash
          set -euo pipefail
          if [[ "$1" == --version ]]; then
            printf '%s\n' '${s.androidCli.version}'
            exit 0
          fi
          test "$LEGACY_SDKMANAGER" = 1
          printf '%s\n' "$@" > "$CLI_ARGUMENTS"
          printf dispatched
          SH
          chmod +x cli-fixture
          printf 'build-tools;37.0.0\nplatforms;android-37\n' > packages
          env -i HOME="$PWD/home" PATH=/no-host-tools \
            ANDROID_CLI_BIN="$PWD/cli-fixture" CLI_ARGUMENTS="$PWD/arguments" \
            ${package}/${package.tvp.android.componentPath}/bin/sdkmanager \
            --sdk_root="$PWD/sdk with spaces" --channel=beta --package_file=packages > result
          test "$(cat result)" = dispatched
          printf '%s\n' "--sdk=$PWD/sdk with spaces" sdk install --beta --no-downgrade \
            build-tools/37.0.0 platforms/android-37 > expected
          ${providers.diffutils}/bin/cmp expected arguments
          printf compatibility-ok
        '';
        tools = [ providers.diffutils ];
        expected = "compatibility-ok";
      };
    };
  }
