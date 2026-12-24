{
  package,
  lib,
  context,
}:
let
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
    ];
    tests = {
      version = {
        script = ''export ANDROID_USER_HOME="$TMPDIR/android-user"; android --no-metrics --version > version.txt; grep -q '${package.version}' version.txt; printf cli-ok'';
        expected = "cli-ok";
      };
      help = {
        script = ''export ANDROID_USER_HOME="$TMPDIR/android-user"; android --no-metrics --help > help.txt; grep -q 'sdk' help.txt; printf sdk-cli'';
        expected = "sdk-cli";
      };
    }
    // lib.optionalAttrs (lib.versionAtLeast package.version "1.1.17123800") {
      analyze-permissions = {
        tools = [
          providers.grep
          package.tvp.declaredTestDependencies.zip
        ];
        script = ''
          export ANDROID_USER_HOME="$TMPDIR/android-user"
          cat > AndroidManifest.xml <<'XML'
          <manifest xmlns:android="http://schemas.android.com/apk/res/android" package="org.tvp.fixture">
            <uses-permission android:name="android.permission.INTERNET" />
          </manifest>
          XML
          zip -q fixture.aar AndroidManifest.xml
          timeout --kill-after=5s 30s android --no-metrics analyze --analysis=permissions fixture.aar > permissions.txt
          grep -Fq android.permission.INTERNET permissions.txt
          printf permissions-ok
        '';
        expected = "permissions-ok";
      };
    };
  }
