# Pack the fixed-output inputs in the layout consumed by bootstrap.py -s.
{ lib, plan }:
let
  dependencies = (builtins.fromJSON (builtins.readFile plan)).dependencies;
  hackage = builtins.filter (dependency: dependency.source == "hackage") dependencies;
  stageDependency =
    dependency:
    let
      release = "${dependency.package}-${dependency.version}";
      url = "https://hackage.haskell.org/package/${release}";
      source = import <nix/fetchurl.nix> {
        url = "${url}/${release}.tar.gz";
        sha256 = dependency.src_sha256;
      };
      cabal = import <nix/fetchurl.nix> {
        name = "${release}-r${toString dependency.revision}.cabal";
        url = "${url}/revision/${toString dependency.revision}.cabal";
        sha256 = dependency.cabal_sha256;
      };
    in
    ''
      cp ${source} ".hadrian-bootstrap-sources/${release}.tar.gz"
      cp ${cabal} ".hadrian-bootstrap-sources/${dependency.package}.cabal"
    '';
in
''
  mkdir .hadrian-bootstrap-sources
  cp ${plan} .hadrian-bootstrap-sources/plan-bootstrap.json
  ${lib.concatMapStrings stageDependency hackage}
  tar --sort=name --owner=0 --group=0 --numeric-owner --mtime=@0 \
    -C .hadrian-bootstrap-sources -czf hadrian-bootstrap-sources.tar.gz .
''
