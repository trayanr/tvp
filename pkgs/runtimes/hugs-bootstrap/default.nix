{ tvp, ... }:
let
  pname = "hugs-bootstrap";
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build.nix;
        deps.bison = tvp.packages.bison_3;
        patches = [
          {
            file = ./patches/0002-hugs-pattern-guards.patch;
            reason = "Add Haskell pattern guards required by the source MicroHs bootstrap; regenerate the parser from the patched grammar with declared Bison.";
          }
          {
            file = ./patches/0003-hugs-bigger-control-stack.patch;
            reason = "Retain the documented MicroHs bootstrap interpreter capacity, confined to this construction profile; the later MicroHs build must also supply an adequate process stack.";
          }
          {
            file = ./patches/0004-bootstrap-posix-cfiles.patch;
            reason = "System.Posix.Internals declares three CFILES, but the bootstrap ffihugs invocation omits them. Link those declared providers so hscore helpers resolve at -O0, preserving the original header linkage and unoptimized GC-sensitive interpreter files.";
          }
          {
            file = ./patches/0005-network-peer-credentials.patch;
            reason = "Enable GNU socket declarations for bundled network 2.0 preprocessing and FFI compilation, and allocate a complete struct ucred rather than one CInt in getPeerCred.";
          }
          {
            file = ./patches/0006-cabal-hsc2hs-c-definitions.patch;
            reason = "Forward Cabal C definitions through hsc2hs --cflag as well as its source-style -D option, so feature macros reach the helper compiler before template headers select libc features.";
          }
          {
            file = ./patches/0007-unix-dynamic-linker-cfiles.patch;
            reason = "Link unix's existing cbits/HsUnix.c provider into the Hugs DynamicLinker.Prim module, as its Process module already does, so both RTLD helpers have out-of-line definitions at -O0.";
          }
          {
            file = ./patches/0008-time-primitive-errors.patch;
            reason = "Preserve the Hugs Int ABI while checking native clock narrowing, calendar NULL results and timezone-adjusted mktime ranges; use calendar normalization to distinguish valid signed -1 seconds from mktime failure for the complete old-time primitive profile.";
          }
        ];
      };
      releases."2006.09" = "sha256-qvrKnKVEVy6+9wu+hrXrCrql18EcC3ZtfbcqRrAivtU=";
    }
  ];
  family = tvp.lib.packages.mkFamily {
    inherit pname versionTable;
    source = tvp.lib.sources.archive {
      url = _: "https://www.haskell.org/hugs/downloads/2006-09/hugs98-plus-Sep2006.tar.gz";
    };
    tests = import ./tests/default.nix;
  };
  canonical = tvp.lib.packages.mkVersions family;
in
{
  recipes.${pname} = family;
  inherit canonical;
  inherit (family) instantiate;
  aliases = tvp.lib.packages.mkAliases { inherit pname versionTable canonical; };
}
