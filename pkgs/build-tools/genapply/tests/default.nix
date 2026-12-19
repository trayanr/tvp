{ package, context, ... }:
let
  tools = package.specification.base.tools;
  genapply = "${package}/bin/genapply";
  reference = "${package}/share/genapply";
  inventory = "${package}/share/doc/genapply/source-inventory.json";
  noRegs = if package.specification.unregistered then "-DNO_REGS=1" else "";
in
context.mkSuite {
  inherit package;
  tests = {
    generation = {
      tools = [ tools.python ];
      script = ''
        printf '%s\n' 'genapply: native generator retains every apply entry and original argument/stdin behavior' >&2
        ${tools.python}/bin/python3 -B ${./assert-generation.py} ${genapply} ${reference}
      '';
      expected = "genapply-generation-ok";
    };
    tables = {
      tools = [ tools.python ];
      script = ''
        printf '%s\n' 'genapply: actual stack-entry and bitmap ABI matches the original indexed interfaces' >&2
        ${genapply} > AutoApply.hc
        ${tools.python}/bin/python3 -B ${./assert-tables.py} ${reference}
      '';
      expected = "genapply-tables-ok";
    };
    configuration = {
      tools = [
        tools.gcc
        tools.python
      ];
      script = ''
        printf '%s\n' 'genapply: compile native consumer of actual configured MachRegs and StgFun headers' >&2
        ${tools.gcc}/bin/gcc -std=c11 -Wall -Wextra -Werror ${noRegs} -I${reference} ${./configuration.c} -o configuration
        ./configuration > observed.json
        ${tools.python}/bin/python3 -B ${./assert-configuration.py} ${package} ${inventory} ${tools.gcc}/bin/gcc
      '';
      expected = "genapply-configuration-ok";
    };
  };
}
