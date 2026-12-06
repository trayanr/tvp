{
  package,
  lib,
  context,
}:
let
  archiveSha256 = builtins.convertHash {
    hash = package.src.outputHash;
    toHashFormat = "base16";
  };
  buildFile = builtins.toFile "build.gradle" (
    builtins.replaceStrings
      [ "@gradleVersion@" "@gradleArchiveSha256@" ]
      [ package.version archiveSha256 ]
      (builtins.readFile ./fixtures/build.gradle)
  );
  source = lib.fileset.toSource {
    root = ./fixtures;
    fileset = lib.fileset.unions [
      ./fixtures/settings.gradle
      ./fixtures/src/main/java/Main.java
    ];
  };
in
context.mkSuite {
  inherit package;
  tools = [
    package.specification.python
    package.tvp.declaredTestDependencies.grep
  ];
  tests = {
    helper-safety = {
      script = "${package.specification.python}/bin/python3 -B ${./test_helpers.py} ${package}/bin/tvp-gradle-seed-wrapper ${../native/render.py} >&2; printf helpers-safe";
      expected = "helpers-safe";
    };
    distribution = {
      script = ''
        ${package.specification.python}/bin/python3 - <<'PY'
        import hashlib
        from pathlib import Path
        archive = Path('${package.distributionArchive}').read_bytes()
        assert archive == Path('${package.src}').read_bytes()
        assert hashlib.sha256(archive).hexdigest() == '${archiveSha256}'
        launcher = Path('${package}/bin/gradle').read_text()
        assert 'export JAVA_HOME=${package.specification.runtime.jdk}' in launcher
        assert 'export PATH=${package.specification.runtime.binPath}:$PATH' in launcher
        assert 'export LD_LIBRARY_PATH=${package.specification.runtime.ldLibraryPath}' in launcher
        assert 'exec "${package}/libexec/gradle/bin/gradle" "$@"' in launcher
        PY
        printf distribution-ok
      '';
      expected = "distribution-ok";
    };
    provider = {
      script = ''test "$GRADLE_HOME" = ${package}/libexec/gradle; test -f "$GRADLE_HOME/lib/gradle-launcher-${package.version}.jar"; printf provider-ok'';
      expected = "provider-ok";
    };
    version = {
      script = ''export GRADLE_USER_HOME="$TMPDIR/gradle"; gradle --offline --no-daemon --version | ${package.specification.python}/bin/python3 -c "import sys; print(next(x.strip().removeprefix('Gradle ') for x in sys.stdin if x.startswith('Gradle ')))" '';
      expected = package.version;
    };
    launcher-options = {
      script = ''
        export GRADLE_USER_HOME="$TMPDIR/gradle"
        JAVA_OPTS='-XshowSettings:properties -Dtvp.gradle.java-options=java-option' \
          GRADLE_OPTS='-Dtvp.gradle.gradle-options=gradle-option' \
          gradle --offline --no-daemon --version > version.log 2> properties.log
        grep -Fq 'tvp.gradle.java-options = java-option' properties.log
        grep -Fq 'tvp.gradle.gradle-options = gradle-option' properties.log
        for library in ${lib.escapeShellArgs (lib.splitString ":" package.specification.runtime.ldLibraryPath)}; do
          grep -Fq "$library" properties.log
        done
        grep -Fxq 'Gradle ${package.version}' version.log
        printf launcher-options
      '';
      expected = "launcher-options";
    };
    native-libraries = {
      script = ''
        export LD_LIBRARY_PATH=${lib.escapeShellArg package.specification.runtime.ldLibraryPath}
        ${package.specification.python}/bin/python3 -B ${./native_libraries.py} \
          ${package}/libexec/gradle/lib ${package.tvp.deps.jdk}/bin/java ${./fixtures/LoadNative.java}
      '';
      expected = "native-libraries";
      tools = [ package.tvp.deps.jdk ];
    };
    project = {
      script = ''
        export GRADLE_USER_HOME="$TMPDIR/gradle" JAVA_HOME=${package.tvp.deps.jdk}
        cp -r ${source}/. .; chmod -R u+w .
        cp ${buildFile} build.gradle
        gradle --offline --no-daemon --console=plain clean check jar > build.log
        grep -q '^gradle-ok' build.log
        jar tf build/libs/tvp-gradle-fixture.jar > jar.list
        grep -q Main.class jar.list
        printf gradle-ok
      '';
      expected = "gradle-ok";
      tools = [
        package.tvp.deps.jdk
        package.tvp.declaredTestDependencies.grep
        package.tvp.declaredTestDependencies.sed
        package.tvp.declaredTestDependencies.findutils
        package.specification.helperPython
      ];
    };
    wrapper = {
      script = ''
        export GRADLE_USER_HOME="$TMPDIR/gradle" JAVA_HOME=${package.tvp.deps.jdk}
        cp -r ${source}/. .; chmod -R u+w .
        cp ${buildFile} build.gradle
        gradle --offline --no-daemon --console=plain wrapper > wrapper.log
        ${package.specification.helperPython}/bin/python3 -c "from pathlib import Path; p=Path('gradlew'); s=p.read_text(); assert s.startswith('#!/bin/sh\n'); p.write_text(s.replace('#!/bin/sh', '#!${package.specification.runtime.shell}/bin/bash', 1))"
        tvp-gradle-seed-wrapper
        ./gradlew --offline --no-daemon --console=plain check > build.log
        grep -q '^gradle-ok' build.log
        printf wrapper-offline
      '';
      expected = "wrapper-offline";
      tools = [
        package.tvp.deps.jdk
        package.tvp.declaredTestDependencies.grep
        package.tvp.declaredTestDependencies.sed
        package.tvp.declaredTestDependencies.findutils
        package.specification.helperPython
      ];
    };
  };
}
