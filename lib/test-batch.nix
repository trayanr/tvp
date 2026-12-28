# Test scope and production links are separate batch decisions. A production
# output must survive in the closure without counting as a passed check.
{ lib }:
let
  validScope =
    name: scope: scope == "installed" || scope == "upstream" || throw "TVP test ${name}: invalid scope";

  # An installed metadata probe can be named upstream-tags. Execution records
  # on older tests are still evidence of an upstream run.
  scopeOf =
    name: test:
    let
      scope = test.scope or test.passthru.scope or "installed";
    in
    assert validScope name scope;
    if test ? upstreamExecution || test ? passthru.upstreamExecution then "upstream" else scope;

  installedChecks =
    tests:
    let
      upstream = builtins.filter (name: scopeOf name tests.${name} == "upstream") (
        builtins.attrNames tests
      );
    in
    builtins.removeAttrs tests upstream;

  # Existing callers and suite overrides use the original argument name.
  checksFor =
    args:
    assert (args ? checks) != (args ? suite) || throw "TVP test batch: supply either checks or suite";
    args.checks or args.suite;

  outputs = producer: lib.genAttrs (producer.outputs or [ "out" ]) (name: producer.${name});
  links =
    checks: productions:
    if productions == { } then
      checks
    else
      let
        productionLinks = builtins.concatMap (
          role:
          let
            selected = outputs productions.${role};
          in
          map (output: {
            name = "produce-${role}-${output}";
            value = selected.${output};
          }) (builtins.attrNames selected)
        ) (builtins.attrNames productions);
        all = checks // builtins.listToAttrs productionLinks;
      in
      assert
        builtins.length (builtins.attrNames all)
        == builtins.length (builtins.attrNames checks) + builtins.length productionLinks
        || throw "TVP test batch: duplicate production or check name";
      all;
in
{
  inherit
    validScope
    scopeOf
    installedChecks
    checksFor
    outputs
    links
    ;
}
