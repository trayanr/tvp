{ pkgs, tvp }:
let
  pname = "old-time-bootstrap";
  versionTable = tvp.lib.packages.mkTable [
    {
      def = {
        builder = ./build.nix;
        patches = [
          {
            file = ./patches/0001-native-contract.patch;
            reason = "Admit actual MicroHs native headers/C support and retain checked native clock helpers shared by every source layout.";
          }
          {
            file = ./patches/0002-legacy-clock-adapters.patch;
            reason = "Preserve checked calendar conversion and zero-month/year arithmetic in the tabbed source layout before1.1.0.2.";
          }
          {
            file = ./patches/era-1.0.0.0.patch;
            reason = "Retain the previously qualified exact fixes for the 1.0.0.0 source boundary and its applicable official semantic backports.";
          }
        ];
        opts.preparation = {
          repairs = [
            "explicit-MicroHs-native-header-and-C-admission"
            "official-epoch-seconds-format-backport"
            "official-one-based-day-of-year-backport"
            "official-zero-calendar-delta-backport"
            "official-plus-fourteen-hour-timezone-backport"
            "normalize-negative-picosecond-borrow"
            "exact-C-time-Real-conversion"
            "native-clock-seconds-and-calendar-field-range-checks"
            "checked-calendar-return-pointers"
            "mktime-status-distinguished-from-valid-minus-one-seconds"
          ];
          hugsPragmaCount = 0;
          hugsPatches = [
            {
              file = ./patches/hugs-calendar-legacy.patch;
              reason = "Retain Hugs calendar range checks in the original tabbed source layout.";
            }
          ];
        };
        deps = {
          cpphs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Preprocess the complete authored System.Time with source-built cpphs1.20.9 and explicit __MHS__ admission, without a fabricated GHC identity.";
          } tvp.packages.cpphs_1_20_9;
          hsc2hs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Generate the full native module from actual installed hsc2hs0.65 and fresh target header/configuration facts.";
          } tvp.packages.hsc2hs_0_65;
          microhs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Use source-built MicroHs0.17 and its actual native makeFFI generation and qualified signed LP64 CTime/CSUSeconds API.";
          } tvp.packages.microhs-bootstrap_0_17_0_0;
          oldLocale = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Complete System.Time formatting consumes the actual old-locale1.0 TimeLocale API, qualified in its complete1.0.0.7 source profile.";
          } tvp.packages.old-locale-bootstrap_1_0_0_7;
        };
      };
      releases = {
        "1.0.0.0" = "sha256-qyGNi9ia9CjJSVwcNx9A9BTtON0Pz8yNuTDQTMOyxrg=";
      };
    }
    {
      def = {
        builder = ./build.nix;
        patches = [
          {
            file = ./patches/0001-native-contract.patch;
            reason = "Admit actual MicroHs native headers/C support and retain checked native clock helpers shared by every source layout.";
          }
          {
            file = ./patches/0002-legacy-clock-adapters.patch;
            reason = "Preserve checked calendar conversion and zero-month/year arithmetic in the tabbed source layout before1.1.0.2.";
          }
          {
            file = ./patches/era-1.0.0.2.patch;
            reason = "Retain the previously qualified exact fixes for the 1.0.0.2 source boundary and its applicable official semantic backports.";
          }
        ];
        opts.preparation = {
          repairs = [
            "explicit-MicroHs-native-header-and-C-admission"
            "explicit-unsafePerformIO-import"
            "official-one-based-day-of-year-backport"
            "official-zero-calendar-delta-backport"
            "official-plus-fourteen-hour-timezone-backport"
            "normalize-negative-picosecond-borrow"
            "exact-C-time-Real-conversion"
            "native-clock-seconds-and-calendar-field-range-checks"
            "checked-calendar-return-pointers"
            "mktime-status-distinguished-from-valid-minus-one-seconds"
          ];
          hugsPragmaCount = 0;
          hugsPatches = [
            {
              file = ./patches/hugs-calendar-legacy.patch;
              reason = "Retain Hugs calendar range checks in the original tabbed source layout.";
            }
          ];
        };
        deps = {
          cpphs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Preprocess the complete authored System.Time with source-built cpphs1.20.9 and explicit __MHS__ admission, without a fabricated GHC identity.";
          } tvp.packages.cpphs_1_20_9;
          hsc2hs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Generate the full native module from actual installed hsc2hs0.65 and fresh target header/configuration facts.";
          } tvp.packages.hsc2hs_0_65;
          microhs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Use source-built MicroHs0.17 and its actual native makeFFI generation and qualified signed LP64 CTime/CSUSeconds API.";
          } tvp.packages.microhs-bootstrap_0_17_0_0;
          oldLocale = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Complete System.Time formatting consumes the actual old-locale1.0 TimeLocale API, qualified in its complete1.0.0.7 source profile.";
          } tvp.packages.old-locale-bootstrap_1_0_0_7;
        };
      };
      releases = {
        "1.0.0.2" = "sha256-XlKsVVtzcairG93V8lVG58KaQlJJI7xAK3cXOK9iw60=";
      };
    }
    {
      def = {
        builder = ./build.nix;
        patches = [
          {
            file = ./patches/0001-native-contract.patch;
            reason = "Admit actual MicroHs native headers/C support and retain checked native clock helpers shared by every source layout.";
          }
          {
            file = ./patches/0002-legacy-clock-adapters.patch;
            reason = "Preserve checked calendar conversion and zero-month/year arithmetic in the tabbed source layout before1.1.0.2.";
          }
          {
            file = ./patches/era-1.0.0.3.patch;
            reason = "Retain the previously qualified exact fixes for the 1.0.0.3 source boundary and its applicable official semantic backports.";
          }
        ];
        opts.preparation = {
          repairs = [
            "explicit-MicroHs-native-header-and-C-admission"
            "explicit-unsafePerformIO-import"
            "official-one-based-day-of-year-backport"
            "official-zero-calendar-delta-backport"
            "official-plus-fourteen-hour-timezone-backport"
            "normalize-negative-picosecond-borrow"
            "exact-C-time-Real-conversion"
            "native-clock-seconds-and-calendar-field-range-checks"
            "checked-calendar-return-pointers"
            "mktime-status-distinguished-from-valid-minus-one-seconds"
          ];
          hugsPragmaCount = 0;
          hugsPatches = [
            {
              file = ./patches/hugs-calendar-legacy.patch;
              reason = "Retain Hugs calendar range checks in the original tabbed source layout.";
            }
          ];
        };
        deps = {
          cpphs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Preprocess the complete authored System.Time with source-built cpphs1.20.9 and explicit __MHS__ admission, without a fabricated GHC identity.";
          } tvp.packages.cpphs_1_20_9;
          hsc2hs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Generate the full native module from actual installed hsc2hs0.65 and fresh target header/configuration facts.";
          } tvp.packages.hsc2hs_0_65;
          microhs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Use source-built MicroHs0.17 and its actual native makeFFI generation and qualified signed LP64 CTime/CSUSeconds API.";
          } tvp.packages.microhs-bootstrap_0_17_0_0;
          oldLocale = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Complete System.Time formatting consumes the actual old-locale1.0 TimeLocale API, qualified in its complete1.0.0.7 source profile.";
          } tvp.packages.old-locale-bootstrap_1_0_0_7;
        };
      };
      releases = {
        "1.0.0.3" = "sha256-LDH5+dACCzMgqy1/v1rsNfqPqoYNttIcNWJpyfnfBW0=";
      };
    }
    {
      def = {
        builder = ./build.nix;
        patches = [
          {
            file = ./patches/0001-native-contract.patch;
            reason = "Admit actual MicroHs native headers/C support and retain checked native clock helpers shared by every source layout.";
          }
          {
            file = ./patches/0002-legacy-clock-adapters.patch;
            reason = "Preserve checked calendar conversion and zero-month/year arithmetic in the tabbed source layout before1.1.0.2.";
          }
          {
            file = ./patches/era-1.0.0.4.patch;
            reason = "Retain the previously qualified exact fixes for the 1.0.0.4 source boundary and its applicable official semantic backports.";
          }
        ];
        opts.preparation = {
          repairs = [
            "explicit-MicroHs-native-header-and-C-admission"
            "explicit-unsafePerformIO-import"
            "official-one-based-day-of-year-backport"
            "official-zero-calendar-delta-backport"
            "normalize-negative-picosecond-borrow"
            "exact-C-time-Real-conversion"
            "native-clock-seconds-and-calendar-field-range-checks"
            "checked-calendar-return-pointers"
            "mktime-status-distinguished-from-valid-minus-one-seconds"
          ];
          hugsPragmaCount = 0;
          hugsPatches = [
            {
              file = ./patches/hugs-calendar-legacy.patch;
              reason = "Retain Hugs calendar range checks in the original tabbed source layout.";
            }
          ];
        };
        deps = {
          cpphs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Preprocess the complete authored System.Time with source-built cpphs1.20.9 and explicit __MHS__ admission, without a fabricated GHC identity.";
          } tvp.packages.cpphs_1_20_9;
          hsc2hs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Generate the full native module from actual installed hsc2hs0.65 and fresh target header/configuration facts.";
          } tvp.packages.hsc2hs_0_65;
          microhs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Use source-built MicroHs0.17 and its actual native makeFFI generation and qualified signed LP64 CTime/CSUSeconds API.";
          } tvp.packages.microhs-bootstrap_0_17_0_0;
          oldLocale = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Complete System.Time formatting consumes the actual old-locale1.0 TimeLocale API, qualified in its complete1.0.0.7 source profile.";
          } tvp.packages.old-locale-bootstrap_1_0_0_7;
        };
      };
      releases = {
        "1.0.0.4" = "sha256-eOoUX6yNLu1n0dpU6wC9QAyZ88BLR1i44Psf2Ow9hmg=";
        "1.0.0.5" = "sha256-mBS39LreGYjNc84wjtvRLJyV+EMCKwSpJCXxu9qLLKk=";
      };
    }
    {
      def = {
        builder = ./build.nix;
        patches = [
          {
            file = ./patches/0001-native-contract.patch;
            reason = "Admit actual MicroHs native headers/C support and retain checked native clock helpers shared by every source layout.";
          }
          {
            file = ./patches/0002-legacy-clock-adapters.patch;
            reason = "Preserve checked calendar conversion and zero-month/year arithmetic in the tabbed source layout before1.1.0.2.";
          }
          {
            file = ./patches/era-1.0.0.6.patch;
            reason = "Retain the previously qualified exact fixes for the 1.0.0.6 source boundary and its applicable official semantic backports.";
          }
        ];
        opts.preparation = {
          repairs = [
            "explicit-MicroHs-native-header-and-C-admission"
            "official-one-based-day-of-year-backport"
            "official-zero-calendar-delta-backport"
            "normalize-negative-picosecond-borrow"
            "exact-C-time-Real-conversion"
            "native-clock-seconds-and-calendar-field-range-checks"
            "checked-calendar-return-pointers"
            "mktime-status-distinguished-from-valid-minus-one-seconds"
          ];
          hugsPragmaCount = 0;
          hugsPatches = [
            {
              file = ./patches/hugs-calendar-legacy.patch;
              reason = "Retain Hugs calendar range checks in the original tabbed source layout.";
            }
          ];
        };
        deps = {
          cpphs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Preprocess the complete authored System.Time with source-built cpphs1.20.9 and explicit __MHS__ admission, without a fabricated GHC identity.";
          } tvp.packages.cpphs_1_20_9;
          hsc2hs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Generate the full native module from actual installed hsc2hs0.65 and fresh target header/configuration facts.";
          } tvp.packages.hsc2hs_0_65;
          microhs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Use source-built MicroHs0.17 and its actual native makeFFI generation and qualified signed LP64 CTime/CSUSeconds API.";
          } tvp.packages.microhs-bootstrap_0_17_0_0;
          oldLocale = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Complete System.Time formatting consumes the actual old-locale1.0 TimeLocale API, qualified in its complete1.0.0.7 source profile.";
          } tvp.packages.old-locale-bootstrap_1_0_0_7;
        };
      };
      releases = {
        "1.0.0.6" = "sha256-3HGbh1mSBRA9l+otcXhVb22yeArMfftdAzOX2/E813g=";
        "1.0.0.7" = "sha256-PS7UW/a5vPgeynkYiThe4R1aMPaEqNpZ8IQxAlsHgVE=";
      };
    }
    {
      def = {
        builder = ./build.nix;
        patches = [
          {
            file = ./patches/0001-native-contract.patch;
            reason = "Admit actual MicroHs native headers/C support and retain checked native clock helpers shared by every source layout.";
          }
          {
            file = ./patches/0002-legacy-clock-adapters.patch;
            reason = "Preserve checked calendar conversion and zero-month/year arithmetic in the tabbed source layout before1.1.0.2.";
          }
          {
            file = ./patches/era-1.1.0.0.patch;
            reason = "Retain the previously qualified exact fixes for the 1.1.0.0 source boundary and its applicable official semantic backports.";
          }
        ];
        opts.preparation = {
          repairs = [
            "explicit-MicroHs-native-header-and-C-admission"
            "official-zero-calendar-delta-backport"
            "normalize-negative-picosecond-borrow"
            "exact-C-time-Real-conversion"
            "native-clock-seconds-and-calendar-field-range-checks"
            "checked-calendar-return-pointers"
            "mktime-status-distinguished-from-valid-minus-one-seconds"
          ];
          hugsPragmaCount = 1;
          hugsPatches = [
            {
              file = ./patches/hugs-calendar-legacy.patch;
              reason = "Retain Hugs calendar range checks in the original tabbed source layout.";
            }
            {
              file = ./patches/hugs-trustworthy.patch;
              reason = "Omit the GHC-only Trustworthy analysis pragma when selecting the real Hugs backend.";
            }
          ];
        };
        deps = {
          cpphs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Preprocess the complete authored System.Time with source-built cpphs1.20.9 and explicit __MHS__ admission, without a fabricated GHC identity.";
          } tvp.packages.cpphs_1_20_9;
          hsc2hs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Generate the full native module from actual installed hsc2hs0.65 and fresh target header/configuration facts.";
          } tvp.packages.hsc2hs_0_65;
          microhs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Use source-built MicroHs0.17 and its actual native makeFFI generation and qualified signed LP64 CTime/CSUSeconds API.";
          } tvp.packages.microhs-bootstrap_0_17_0_0;
          oldLocale = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Complete System.Time formatting consumes the actual old-locale1.0 TimeLocale API, qualified in its complete1.0.0.7 source profile.";
          } tvp.packages.old-locale-bootstrap_1_0_0_7;
        };
      };
      releases = {
        "1.1.0.0" = "sha256-51XnpbhdO01cbVMIVZq4z8ZFIo8uU9oKiffgPyaP8cM=";
        "1.1.0.1" = "sha256-GDHTTSLxdqq5PnZ8vNPgLjetzQjal7a24vxhYI93aL8=";
      };
    }
    {
      def = {
        builder = ./build.nix;
        patches = [
          {
            file = ./patches/0001-native-contract.patch;
            reason = "Admit actual MicroHs native headers/C support and retain checked native clock helpers shared by every source layout.";
          }
          {
            file = ./patches/0003-modern-clock-adapters.patch;
            reason = "Preserve checked calendar conversion, exact C time values and mktime status in the space-indented1.1.0.2 source layout.";
          }
          {
            file = ./patches/era-1.1.0.2.patch;
            reason = "Retain the previously qualified exact fixes for the 1.1.0.2 source boundary and its applicable official semantic backports.";
          }
        ];
        opts.preparation = {
          repairs = [
            "explicit-MicroHs-native-header-and-C-admission"
            "official-zero-calendar-delta-backport"
            "normalize-negative-picosecond-borrow"
            "exact-C-time-Real-conversion"
            "native-clock-seconds-and-calendar-field-range-checks"
            "checked-calendar-return-pointers"
            "mktime-status-distinguished-from-valid-minus-one-seconds"
          ];
          hugsPragmaCount = 1;
          hugsPatches = [
            {
              file = ./patches/hugs-calendar-modern.patch;
              reason = "Retain Hugs calendar range checks in the space-indented source layout.";
            }
            {
              file = ./patches/hugs-trustworthy.patch;
              reason = "Omit the GHC-only Trustworthy analysis pragma when selecting the real Hugs backend.";
            }
          ];
        };
        deps = {
          cpphs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Preprocess the complete authored System.Time with source-built cpphs1.20.9 and explicit __MHS__ admission, without a fabricated GHC identity.";
          } tvp.packages.cpphs_1_20_9;
          hsc2hs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Generate the full native module from actual installed hsc2hs0.65 and fresh target header/configuration facts.";
          } tvp.packages.hsc2hs_0_65;
          microhs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Use source-built MicroHs0.17 and its actual native makeFFI generation and qualified signed LP64 CTime/CSUSeconds API.";
          } tvp.packages.microhs-bootstrap_0_17_0_0;
          oldLocale = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Complete System.Time formatting consumes the actual old-locale1.0 TimeLocale API, qualified in its complete1.0.0.7 source profile.";
          } tvp.packages.old-locale-bootstrap_1_0_0_7;
        };
      };
      releases = {
        "1.1.0.2" = "sha256-OXD8bo0kBheaOfUd0GN1wdT5injrWM/eCOpV3fldONs=";
        "1.1.0.3" = "sha256-HMsViw94UXFdNrdXxSOwJsoVQeIDDQIjmAK6ObQRK8E=";
        "1.1.0.4" = "sha256-HiLrf3uSSmdvUuMXkXs7Xuzu4Rx070vGCcC87GJMFm8=";
        "1.1.0.5" = "sha256-CRZ2hLf42xJqrVlGMwPSque0dN1l5rAWs+oEOa02qZ8=";
      };
    }
    {
      def = {
        builder = ./build.nix;
        patches = [
          {
            file = ./patches/0001-native-contract.patch;
            reason = "Admit actual MicroHs native headers/C support and retain checked native clock helpers shared by every source layout.";
          }
          {
            file = ./patches/0003-modern-clock-adapters.patch;
            reason = "Preserve checked calendar conversion, exact C time values and mktime status in the space-indented1.1.0.2 source layout.";
          }
          {
            file = ./patches/era-1.1.1.0.patch;
            reason = "Retain the previously qualified exact fixes for the 1.1.1.0 source boundary and its applicable official semantic backports.";
          }
        ];
        opts.preparation = {
          repairs = [
            "explicit-MicroHs-native-header-and-C-admission"
            "normalize-negative-picosecond-borrow"
            "exact-C-time-Real-conversion"
            "native-clock-seconds-and-calendar-field-range-checks"
            "checked-calendar-return-pointers"
            "mktime-status-distinguished-from-valid-minus-one-seconds"
          ];
          hugsPragmaCount = 2;
          hugsPatches = [
            {
              file = ./patches/hugs-calendar-modern.patch;
              reason = "Retain Hugs calendar range checks in the space-indented source layout.";
            }
            {
              file = ./patches/hugs-pragmas-final.patch;
              reason = "Omit the final source era's GHC-only CApiFFI and Trustworthy pragmas for the Hugs primitive profile.";
            }
          ];
        };
        deps = {
          cpphs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Preprocess the complete authored System.Time with source-built cpphs1.20.9 and explicit __MHS__ admission, without a fabricated GHC identity.";
          } tvp.packages.cpphs_1_20_9;
          hsc2hs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Generate the full native module from actual installed hsc2hs0.65 and fresh target header/configuration facts.";
          } tvp.packages.hsc2hs_0_65;
          microhs = tvp.lib.packages.withConstraint {
            category = "construction";
            reason = "Use source-built MicroHs0.17 and its actual native makeFFI generation and qualified signed LP64 CTime/CSUSeconds API.";
          } tvp.packages.microhs-bootstrap_0_17_0_0;
          oldLocale = tvp.lib.packages.withConstraint {
            category = "compatibility";
            reason = "Complete System.Time formatting consumes the actual old-locale1.0 TimeLocale API, qualified in its complete1.0.0.7 source profile.";
          } tvp.packages.old-locale-bootstrap_1_0_0_7;
        };
      };
      releases = {
        "1.1.1.0" = "sha256-LEQNO8JoDe/LN5pLXmRpxd/x00ADdKrGBSPO94w9lqs=";
      };
    }
  ];
  source = tvp.lib.sources.archive {
    url = version: "https://hackage.haskell.org/package/old-time-${version}/old-time-${version}.tar.gz";
    discovery = {
      type = "json-index";
      url = "https://hackage.haskell.org/package/old-time.json";
      selector = "keys[]";
      include = version: builtins.match "[0-9]+(\\.[0-9]+)*" version != null;
    };
  };
  tests = import ./tests/default.nix;
  family = tvp.lib.packages.mkFamily {
    inherit
      pname
      versionTable
      source
      tests
      ;
  };
  canonical = tvp.lib.packages.mkVersions family;
  # The compiler/primitive ABI has a different complete procedure. Reuse the
  # single literal release/hash table, with a complete independent definition;
  # the Hugs definition names its own interpreter and primitive providers.
  hugsFamily = tvp.lib.packages.mkFamily {
    inherit pname source tests;
    versionTable = builtins.mapAttrs (
      _: release:
      release
      // {
        def = {
          name = release.def.name;
          builder = ./build-hugs.nix;
          patches = release.def.patches ++ release.def.opts.preparation.hugsPatches;
          opts.preparation = release.def.opts.preparation;
          deps = {
            cpphs = tvp.lib.packages.withConstraint {
              category = "construction";
              reason = "Select the real __HUGS__ source branch with the declared source-built cpphs1.20.9 preprocessor.";
            } tvp.packages.cpphs_1_20_9;
            hugs = tvp.lib.packages.withConstraint {
              category = "construction";
              reason = "Use the actual Sep2006 Hugs.Time primitive ABI and its checked signed-Int32 clock profile, including owning errno/range repairs.";
            } tvp.packages.hugs-bootstrap_2006_09;
            oldLocale = tvp.lib.packages.withConstraint {
              category = "compatibility";
              reason = "Load the complete classic System.Locale1.0.0.7 source provider with the Hugs Prelude class identities.";
            } tvp.packages.old-locale-bootstrap_1_0_0_7;
          };
        };
      }
    ) versionTable;
  };
  variants = tvp.lib.packages.mkVariants (
    hugsFamily
    // {
      inherit pkgs;
      profiles.hugs = {
        base = hugsFamily.versionTable."1.1.1.0".def.base;
        versions = builtins.mapAttrs (_: _: { }) versionTable;
      };
    }
  );
in
{
  recipes.${pname} = family;
  inherit canonical variants;
  inherit (family) instantiate;
  aliases = tvp.lib.packages.mkAliases { inherit pname versionTable canonical; };
}
