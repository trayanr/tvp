{ package, lib }:
let
  inherit (package.tvp.declaredTestDependencies) androidBuildTools androidPlatform jdk;
  inherit (package.specification) gnumake grep;
  fixture = ../../../sdks/android-build-tools/tests/fixtures;
in
{
  tools = [
    androidBuildTools
    gnumake
    grep
    jdk
  ];
  script = ''
    mkdir sdk android-user-home
    ln -s ${androidBuildTools}/libexec/android-sdk/build-tools sdk/build-tools
    ln -s ${androidPlatform}/libexec/android-sdk/platforms sdk/platforms
    export ANDROID_USER_HOME="$PWD/android-user-home"
    cat > CMakeLists.txt <<'CMAKE'
    cmake_minimum_required(VERSION 4.5)
    project(TvpApk VERSION 1.0.0 LANGUAGES NONE)
    install(FILES ${fixture}/AndroidManifest.xml DESTINATION .)
    install(DIRECTORY ${fixture}/res DESTINATION .)
    set(CPACK_PACKAGE_FILE_NAME tvp-fixture)
    set(CPACK_APK_JAVA_SOURCE_DIRECTORIES ${fixture})
    set(CPACK_APK_JAVA_VERSION 8)
    set(CPACK_APK_MIN_SDK_VERSION 24)
    include(CPack)
    CMAKE
    cmake -S . -B build -G 'Unix Makefiles' -DCMAKE_MAKE_PROGRAM=${gnumake}/bin/make \
      -DCPACK_APK_SDK_ROOT="$PWD/sdk" -DCPACK_APK_JAVA_HOME=${lib.escapeShellArg (toString jdk)} >&2
    timeout --kill-after=5s 120s cpack -G APK --config build/CPackConfig.cmake -B "$PWD/packages" >&2
    apk=packages/tvp-fixture.apk
    apksigner verify --verbose --min-sdk-version 24 "$apk" > signature.txt
    grep -Fxq Verifies signature.txt
    cmake -E tar tf "$apk" > contents.txt
    grep -Fxq classes.dex contents.txt
    aapt2 dump badging "$apk" > badging.txt
    grep -Fq "package: name='tvp.fixture'" badging.txt
    printf signed-apk
  '';
  expected = "signed-apk";
}
