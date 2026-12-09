# Missing feeds must fail admission while documented exceptions remain visible.
{ manifest, lib }:
let
  admit = import ../upstream-discovery-policy.nix { inherit lib; };
  configured = {
    pname = "configured";
    upstream = {
      type = "git-tags";
      url = "https://example.invalid/project.git";
    };
  };
  unknown = {
    pname = "unknown";
    upstream = null;
  };
  documented = unknown // {
    discoveryException = "No public release index; pinned vendor snapshot, tracked on #123.";
  };
  rejects = rows: !(builtins.tryEval (builtins.deepSeq (admit rows) true)).success;
  positive = admit [
    configured
    documented
  ];
  contracts = {
    missingRejected = rejects [ unknown ];
    unknownAdapterRejected = rejects [
      (
        configured
        // {
          upstream = configured.upstream // {
            type = "not-an-adapter";
          };
        }
      )
    ];
    missingJsonSelectorRejected = rejects [
      (
        configured
        // {
          upstream = configured.upstream // {
            type = "json-index";
          };
        }
      )
    ];
    missingAndroidPrefixRejected = rejects [
      (
        configured
        // {
          upstream = configured.upstream // {
            type = "android-repository";
          };
        }
      )
    ];
    emptyFeedRejected = rejects [ (configured // { upstream = { }; }) ];
    blankExceptionRejected = rejects [ (unknown // { discoveryException = " \n\t"; }) ];
    ambiguousExceptionRejected = rejects [
      (configured // { discoveryException = "Stale exception"; })
    ];
    emptyCatalogueRejected = rejects [ ];
    documentedExceptionReported =
      positive.exceptions == [
        {
          family = "unknown";
          reason = documented.discoveryException;
        }
      ];
    configuredAdmitted = positive.configured == 1 && positive.families == 2;
  };
in
assert builtins.all (value: value) (builtins.attrValues contracts);
{
  inherit contracts;
  catalogue = admit (builtins.fromJSON (builtins.readFile manifest));
}
