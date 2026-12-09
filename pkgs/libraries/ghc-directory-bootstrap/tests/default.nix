{ package, context, ... }:
let
  tools = package.specification.base.tools;
  sdk = "${package}/bin/mhs-ghc-directory";
  fixture = mode: ''
    ${tools.python}/bin/python3 -B ${./fixtures.py} setup
    cp ${./common.hs} Checks.hs
    cp ${mode} Main.hs
    printf '%s\n' 'ghc-directory: compile complete installed Directory source profile' >&2
    ${sdk} Main -oprogram >&2
  '';
in
context.mkSuite {
  inherit package;
  tests = {
    timestamps = {
      tools = [ tools.python ];
      script = fixture ./timestamps.hs + ''
        ./program
      '';
      expected = "ghc-directory-timestamps-ok";
    };
    paths = {
      tools = [
        tools.python
        tools.coreutils
      ];
      script = fixture ./paths.hs + ''
        # A stat-based FIFO existence check must not wait for a reader/writer.
        ${tools.coreutils}/bin/timeout 30 ./program
        ${tools.python}/bin/python3 -B ${./fixtures.py} paths
      '';
      expected = "ghc-directory-paths-ok";
    };
    permissions = {
      tools = [ tools.python ];
      script = fixture ./permissions.hs + ''
        ./program
        ${tools.python}/bin/python3 -B ${./fixtures.py} permissions
      '';
      expected = "ghc-directory-permissions-ok";
    };
  };
}
