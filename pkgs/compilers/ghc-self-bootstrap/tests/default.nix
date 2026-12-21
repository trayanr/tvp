# Apply the common native interface assertions independently to every stage.
args@{ package, context, ... }:
let
  inherited = import ../../ghc-native-bootstrap/tests/default.nix args;
  spec = package.specification;
  previous = spec.ghc;
  previousLayout = previous.specification.sourceLayout;
  tools = spec.base.tools;
in
inherited
// (
  if spec.buildFeatures.bootstrapStage == 5 then
    context.mkSuite {
      inherit package;
      tests.fixedpoint = {
        tools = [
          tools.diffutils
          tools.findutils
          previous
        ];
        script = ''
          export LC_ALL=C LANG=C TZ=UTC0
          test '${toString previous.specification.buildFeatures.bootstrapStage}' = 4
          current=${package}/${spec.sourceLayout.compilerModuleDirectory}
          previous=${previous}/${previousLayout.compilerModuleDirectory}
          current_order=${package}/${spec.sourceLayout.moduleOrder}
          previous_order=${previous}/${previousLayout.moduleOrder}
          test "$(wc -l < "$current_order")" = 220
          test "$(wc -l < "$previous_order")" = 220
          sort -u "$current_order" > current-order.tsv
          sort -u "$previous_order" > previous-order.tsv
          test "$(wc -l < current-order.tsv)" = 220
          ${tools.diffutils}/bin/cmp current-order.tsv previous-order.tsv >&2
          : > expected-hcs.txt
          while IFS=$'\t' read -r module source; do
            case "$source" in
              *.hs|*.lhs) printf '%s.hc\n' "''${source%.*}" >> expected-hcs.txt ;;
              *) printf 'invalid compiler source path: %s\n' "$source" >&2; exit 1 ;;
            esac
          done < current-order.tsv
          sort -u expected-hcs.txt > expected-hcs.sorted
          test "$(wc -l < expected-hcs.sorted)" = 220
          (cd "$current" && ${tools.findutils}/bin/find . -name '*.hc' -printf '%P\n' | sort) > current-hcs.txt
          (cd "$previous" && ${tools.findutils}/bin/find . -name '*.hc' -printf '%P\n' | sort) > previous-hcs.txt
          ${tools.diffutils}/bin/cmp expected-hcs.sorted current-hcs.txt >&2
          ${tools.diffutils}/bin/cmp expected-hcs.sorted previous-hcs.txt >&2
          compared=0
          while IFS= read -r source; do
            test -s "$current/$source"
            test -s "$previous/$source"
            test ! -L "$current/$source"
            test ! -L "$previous/$source"
            ${tools.diffutils}/bin/cmp "$current/$source" "$previous/$source" >&2
            compared=$((compared + 1))
          done < expected-hcs.sorted
          test "$compared" = 220
          printf '%s\n' ghc-self-fixedpoint-ok
        '';
        expected = "ghc-self-fixedpoint-ok";
      };
    }
  else
    { }
)
