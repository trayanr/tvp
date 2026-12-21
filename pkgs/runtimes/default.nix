{ pkgs, tvp }:
tvp.lib.packages.mergeNamespaces {
  dart = import ./dart { inherit pkgs tvp; };
  dart-bootstrap = import ./dart-bootstrap { inherit pkgs tvp; };
  jdk-bootstrap = import ./jdk-bootstrap { inherit pkgs tvp; };
  jdk = import ./jdk { inherit pkgs tvp; };
  nodejs = import ./nodejs { inherit pkgs tvp; };
  npm = import ./npm { inherit pkgs tvp; };
  bash = import ./bash { inherit pkgs tvp; };
  hugs-bootstrap = import ./hugs-bootstrap { inherit pkgs tvp; };
  microhs-bootstrap = import ./microhs-bootstrap { inherit pkgs tvp; };
  ghc-rts-bootstrap = import ./ghc-rts-bootstrap { inherit tvp; };
  perl = import ./perl { inherit pkgs tvp; };
  python-minimal = import ./python-minimal { inherit pkgs tvp; };
  php = import ./php { inherit pkgs tvp; };
  php-extensions = import ./php/extensions { inherit pkgs tvp; };
  ruby = import ./ruby { inherit pkgs tvp; };
  tcl = import ./tcl { inherit pkgs tvp; };
  python = import ./python { inherit pkgs tvp; };
  python-build = import ./python-build { inherit pkgs tvp; };
}
