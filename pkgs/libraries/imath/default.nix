{ tvp, ... }:
tvp.lib.package {
  pname = "imath";

  versions = [
    {
      builder = ./build.nix;
      releases."3.2.3" = "sha256-cvSY5wc4kKKhuHDkU5CKB8lyX50ThFJwQ6OFeL+07zE=";
    }
  ];

  source = tvp.lib.sources.archive {
    url =
      version:
      "https://github.com/AcademySoftwareFoundation/Imath/releases/download/v${version}/Imath-${version}.tar.gz";
    discovery = {
      type = "git-tags";
      url = "https://github.com/AcademySoftwareFoundation/Imath";
      prefix = "v";
    };
  };
  tests = import ./tests.nix;
}
