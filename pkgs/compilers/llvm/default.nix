{ tvp, ... }:
let
  pname = "llvm";
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build-3.0.0.nix;
        base = tvp.bases.gcc_9.full;
        deps = {
          python = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "LLVM3.0's installed helper scripts use the Python2 source syntax; retain the declared native Python2.7 provider rather than rewriting the installed interface to Python3.";
          } tvp.packages.python_2_7_18;
          perl = tvp.packages.perl_5;
          libffi = tvp.packages.libffi_3;
          doxygen = tvp.packages.doxygen;
          binutils = tvp.packages.binutils_2;
          gccRuntime = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Use the actual C++/libgcc runtime of the source-owned GCC9 construction base selected for this C++98 LLVM source era.";
          } tvp.bases.gcc_9.full.tools.gcc.cc;
        };
      };
      # Upstream's tag/discovery version is 3.0.0; the official archive and
      # llvm-config identify that same release as 3.0. Preserve both identities.
      releases."3.0.0" = "519eb11d3499ce99c6ffdb8718651fc91425ed7690eac91c8d6853474f7c0477";
    }
    {
      def = {
        builder = ./build-3.7.1.nix;
        base = tvp.bases.gcc_9.full;
        deps = {
          python = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "LLVM3.7's original build and utility scripts use Python2; retain the native Python2.7 provider.";
          } tvp.packages.python_2_7_18;
          perl = tvp.packages.perl_5;
          libffi = tvp.packages.libffi_3;
          zlib = tvp.packages.zlib_1;
          ncurses = tvp.packages.ncurses_6;
          doxygen = tvp.packages.doxygen;
          go = tvp.packages.go;
          binutils = tvp.packages.binutils_2;
          gccRuntime = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Match the actual C++ runtime of the source-owned GCC9 base used for LLVM3.7's original C++11 ABI.";
          } tvp.bases.gcc_9.full.tools.gcc.cc;
        };
      };
      releases."3.7.1" = "be7794ed0cec42d6c682ca8e3517535b54555a3defabec83554dbc74db545ad5";
    }
    {
      def = {
        builder = ./build-7.1.0.nix;
        base = tvp.bases.gcc_9.full;
        deps = {
          python = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "LLVM7 explicitly requires Python2.7 and rejects Python3; preserve its native authored scripts and Python C API bindings.";
          } tvp.packages.python_2_7_18;
          perl = tvp.packages.perl_5;
          libffi = tvp.packages.libffi_3;
          zlib = tvp.packages.zlib_1;
          ncurses = tvp.packages.ncurses_6;
          libxml2 = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Keep the real libxml2 manifest interface without ICU's newer libstdc++ ABI, incompatible with this GCC9 core SDK construction runtime.";
          } (tvp.packages.libxml2_2.override { icu = null; });
          doxygen = tvp.packages.doxygen;
          go = tvp.packages.go;
          binutils = tvp.packages.binutils_2;
          gccRuntime = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Match the actual C++ runtime of the source-owned GCC9 base used for LLVM7's C++11 core SDK.";
          } tvp.bases.gcc_9.full.tools.gcc.cc;
        };
      };
      releases."7.1.0" = "1bcc9b285074ded87b88faaedddb88e6b5d6c331dfcfb57d7f3393dd622b3764";
    }
    {
      def = {
        builder = ./build-11.1.0.nix;
        # Older sources assume transitive standard-library includes that fail
        # on GCC 13 and newer. Use the retained source-owned construction base.
        base = tvp.bases.gcc_9.full;
        deps = {
          # The historical installed scripts use imp and distutils.
          python = tvp.packages.python_3_11;
          zlib = tvp.packages.zlib_1;
          libffi = tvp.packages.libffi_3;
          libxml2 = tvp.lib.packages.withConstraint {
            reason = "The standard ICU provider requires newer libstdc++ symbols than the GCC 9 host runtime provides.";
          } (tvp.packages.libxml2_2.override { icu = null; });
          rawGCC = tvp.packages.gcc_13;
          cxxRuntime = tvp.packages.gcc_13;
          gccRuntime = tvp.packages.gcc_13;
          libc = tvp.packages.glibc_2;
          targetBinutils = tvp.packages.binutils_2;
        };
      };
      releases = {
        "11.1.0" = "sha256-dNJSkVn9EYw+rG+QEHtWEbzMb2R/3qEEAkGD6NXiWDE=";
        "14.0.6" = "sha256-izz9e8aVvWzqDzf1PwmB80+HSW554lKYdP0DovndOoo=";
      };
    }
    {
      def = {
        builder = ./build-owned-23.1.4.nix;
        deps = {
          zlib = tvp.packages.zlib_1;
          zstd = tvp.packages.zstd_1;
          libffi = tvp.packages.libffi_3;
          libxml2 = tvp.packages.libxml2_2;
          # These are installed target interfaces, not the construction compiler.
          rawGCC = tvp.packages.gcc_16;
          cxxRuntime = tvp.packages.gcc_16;
          gccRuntime = tvp.packages.gcc_16;
          libc = tvp.packages.glibc_2;
          targetBinutils = tvp.packages.binutils_2;
        };
      };
      releases."23.1.4" = "sha256-gZ7Pc1Hxpm92stcB2JQvqvX66zJMuQydWwkN4UJDS7I=";
    }
  ];
  family = tvp.lib.packages.mkFamily {
    inherit pname versionTable;
    source = tvp.lib.sources.archive {
      url =
        version:
        if version == "3.0.0" then
          "https://releases.llvm.org/3.0/llvm-3.0.tar.gz"
        else if version == "3.7.1" then
          "https://releases.llvm.org/3.7.1/llvm-3.7.1.src.tar.xz"
        else if version == "7.1.0" then
          "https://releases.llvm.org/7.1.0/llvm-7.1.0.src.tar.xz"
        else
          "https://github.com/llvm/llvm-project/releases/download/llvmorg-${version}/llvm-project-${version}.src.tar.xz";
      discovery = {
        type = "git-tags";
        url = "https://github.com/llvm/llvm-project";
        prefix = "llvmorg-";
        include = version: builtins.match "[0-9]+(\\.[0-9]+)+" version != null;
      };
    };
    tests =
      args:
      if args.package.version == "3.0.0" then
        import ./tests/3.0.0/default.nix args
      else if args.package.version == "3.7.1" then
        import ./tests/3.7.1/default.nix args
      else if args.package.version == "7.1.0" then
        import ./tests/7.1.0/default.nix args
      else
        (import ./tests/installed.nix args)
        // (
          if (args.package.specification.installedInterface.orcV1 or null) != null then
            import ./tests/jit.nix args
          else
            { }
        );
  };
  canonical = tvp.lib.packages.mkVersions family;
in
{
  recipes.llvm = family;
  inherit canonical;
  inherit (family) instantiate;
  aliases = tvp.lib.packages.mkAliases { inherit pname versionTable canonical; } // {
    clang = canonical.llvm_23_1_4;
    clang_11 = canonical.llvm_11_1_0;
    clang_11_1_0 = canonical.llvm_11_1_0;
    clang_14 = canonical.llvm_14_0_6;
    clang_14_0_6 = canonical.llvm_14_0_6;
    clang_23_1_4 = canonical.llvm_23_1_4;
    lld = canonical.llvm_23_1_4;
    lld_11 = canonical.llvm_11_1_0;
    lld_11_1_0 = canonical.llvm_11_1_0;
    lld_14 = canonical.llvm_14_0_6;
    lld_14_0_6 = canonical.llvm_14_0_6;
    lld_23_1_4 = canonical.llvm_23_1_4;
  };
}
