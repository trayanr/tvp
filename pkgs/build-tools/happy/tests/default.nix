args@{ package, ... }:
if package.specification.buildFeatures.nativeGhc or false then
  if package.version == "1.20.1.1" then
    import ./native-1.20.1.1.nix args
  else if package.version == "1.19.12" then
    import ./native-1.19.12.nix args
  else if package.version == "1.19.4" then
    import ./native-1.19.4.nix args
  else if package.version == "1.18.6" then
    import ./native-1.18.6.nix args
  else if package.version == "1.18.4" then
    import ./native-1.18.4.nix args
  else
    import ./native-1.16.nix args
else
  import ./microhs.nix args
