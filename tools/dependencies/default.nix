{ ownedCLI, python3 }:
ownedCLI.python {
  name = "tvp-dependencies";
  inherit python3;
  files = {
    "report.py" = ./report.py;
    "recursive.py" = ./recursive.py;
    "package_report.py" = ./package_report.py;
    "output_files.py" = ./output_files.py;
    "tree.py" = ./tree.py;
  };
  entrypoint = "report.py";
  systemVariable = "TVP_DEPENDENCIES_SYSTEM";
}
