args@{ package, ... }:
if package.specification.buildFeatures.nativeGhc or false then
  import ./native-1.16.nix args
else
  import ./microhs.nix args
