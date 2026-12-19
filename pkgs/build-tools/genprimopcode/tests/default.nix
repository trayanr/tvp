{ package, context, ... }:
let
  tools = package.specification.base.tools;
  genprimopcode = "${package}/bin/genprimopcode";
  reference = "${package}/share/genprimopcode";
in
context.mkSuite {
  inherit package;
  tests = {
    modes = {
      tools = [ tools.python ];
      script = ''
        cp ${./fixture.txt} fixture.txt
        for mode in data-decl has-side-effects out-of-line commutable needs-wrapper can-fail \
          strictness usage primop-primop-info primop-tag primop-list make-haskell-wrappers make-latex-doc; do
          printf '%s\n' "genprimopcode: installed --$mode on complete authored fixture" >&2
          ${genprimopcode} "--$mode" < fixture.txt > "$mode.out"
        done
        ${tools.python}/bin/python3 -B ${./assert-modes.py}
      '';
      expected = "genprimopcode-modes-ok";
    };
    reference = {
      tools = [
        tools.gcc
        tools.python
      ];
      script = ''
        printf '%s\n' 'genprimopcode: preprocess the actual GHC table using selected native C target facts' >&2
        ${tools.gcc}/bin/gcc -dM -E -x c /dev/null > target-macros.txt
        cat > config.h <<'HEADER'
        /* Native target facts supplied by the actual selected GCC preprocessor. */
        #define SIZEOF_CHAR 1
        #define SIZEOF_UNSIGNED_CHAR 1
        #define SIZEOF_SHORT __SIZEOF_SHORT__
        #define SIZEOF_UNSIGNED_SHORT __SIZEOF_SHORT__
        #define SIZEOF_INT __SIZEOF_INT__
        #define SIZEOF_UNSIGNED_INT __SIZEOF_INT__
        #define SIZEOF_VOID_P __SIZEOF_POINTER__
        #define SIZEOF_LONG __SIZEOF_LONG__
        #define SIZEOF_LONG_LONG __SIZEOF_LONG_LONG__
        #define SIZEOF_UNSIGNED_LONG_LONG __SIZEOF_LONG_LONG__
        #define HAVE_LONG_LONG 1
        HEADER
        ${tools.gcc}/bin/gcc -E -P -traditional-cpp -x c -I. -I${reference} \
          ${reference}/primops.txt.pp > primops.txt
        for mode in data-decl primop-list primop-tag primop-primop-info make-haskell-wrappers; do
          printf '%s\n' "genprimopcode: installed --$mode on complete original GHC primitive table" >&2
          ${genprimopcode} "--$mode" < primops.txt > "$mode.out"
        done
        ${tools.python}/bin/python3 -B ${./assert-reference.py}
      '';
      expected = "genprimopcode-reference-ok";
    };
    failures = {
      tools = [ tools.python ];
      script = ''
        cp ${./fixture.txt} fixture.txt
        ${tools.python}/bin/python3 -B ${./assert-failures.py} ${genprimopcode}
      '';
      expected = "genprimopcode-failures-ok";
    };
  };
}
