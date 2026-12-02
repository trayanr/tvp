{
  ownedCLI,
  python3,
  grype,
  dependencies,
}:
ownedCLI.python {
  name = "tvp";
  inherit python3;
  runtimeInputs = [ grype dependencies ];
  files = {
    "cli.py" = ./cli.py;
    "report.py" = ./report.py;
    "audit.py" = ./audit.py;
    "audit_grype.py" = ./audit_grype.py;
    "audit_osv.py" = ./audit_osv.py;
    "dependencies.json" = builtins.toFile "tvp-dependencies-config.json" (
      builtins.toJSON { flake = "path:${../..}"; }
    );
  };
  entrypoint = "cli.py";
  systemVariable = "TVP_CONSUMER_SYSTEM";
}
