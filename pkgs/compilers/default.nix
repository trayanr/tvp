{ pkgs, tvp }:
tvp.lib.packages.mergeNamespaces {
  llvm = import ./llvm { inherit pkgs tvp; };
  ghc-bootstrap = import ./ghc-bootstrap { inherit pkgs tvp; };
  ghc-native-bootstrap = import ./ghc-native-bootstrap { inherit tvp; };
  ghc-self-bootstrap = import ./ghc-self-bootstrap { inherit pkgs tvp; };
  ghc-boot-bootstrap = import ./ghc-boot-bootstrap { inherit tvp; };
  ghc-installed-bootstrap = import ./ghc-installed-bootstrap { inherit tvp; };
  ghc = import ./ghc { inherit pkgs tvp; };
  go = import ./go { inherit pkgs tvp; };
  go-bootstrap = import ./go-bootstrap { inherit pkgs tvp; };
  rust = import ./rust { inherit pkgs tvp; };
  gcc = import ./gcc { inherit pkgs tvp; };
}
