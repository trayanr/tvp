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
  # Use the same small web/compiler/package assertions as the source SDK,
  # bound to this exact upstream binary SDK and its declared test providers.
  sdk = import ../../dart/tests/installed.nix { inherit package lib context; };
in
(context.mkSuite {
  inherit package;
  tools = [
    providers.coreutils
    package.specification.gawk
    providers.grep
    providers.sed
    providers.diffutils
    providers.binutils
  ];
  tests = {
    version = {
      script = "dart --version 2>&1 | awk '{print $4}' ";
      expected = package.version;
    };
    compiler = {
      script = ''
        export DART_SUPPRESS_ANALYTICS=true XDG_CONFIG_HOME="$PWD/config" PUB_CACHE="$PWD/cache"
        cp ${./fixtures/main.dart} main.dart
        dart run main.dart > jit
        grep -x 42 jit >/dev/null
        dart compile exe main.dart -o answer > compile.log
        ./answer
      '';
      expected = "42";
    };
    payload = {
      tools = [
        providers.python
        providers.patchelf
      ];
      script = ''
        ${providers.python}/bin/python3 -B ${./payload.py} ${package.specification.src} \
          ${package.artifact} ${package} ${package.tvp.dynamicLinker} ${providers.patchelf}/bin/patchelf
      '';
      expected = "payload-preserved";
    };
  };
})
// {
  inherit (sdk) javascript wasm pub;
}
