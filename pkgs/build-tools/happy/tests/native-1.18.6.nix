args@{ package, ... }:
let
  spec = package.specification;
  tools = spec.base.tools;
in
import ./native-1.18.4.nix (
  args
  // {
    comparisonPatch = ./parser-eof-1.18.6.patch;
    additionalTools = [ tools.python tools.gcc ];
    additionalOrdinary = ''
      # These are source-generation checks, not a GHC build. The six release
      # parsers are pristine comparison data; only authored grammars are inputs.
      mkdir ghc-parsers
      (
        cd ghc-parsers
        ${tools.python}/bin/python3 -B ${./extract-ghc-parsers.py} ${spec.ghcParserSource}
        cp -r authored regenerated
        chmod -R u+w regenerated expected
        (
          cd expected
          ${tools.patch}/bin/patch --batch --fuzz=0 -p1 < ${./parser-eof-ghc-7.4.2.patch} > comparison-patch.log 2>&1 || { cat comparison-patch.log >&2; exit 1; }
          cat comparison-patch.log >&2
          if ${tools.grep}/bin/grep -E 'fuzz|offset' comparison-patch.log; then exit 1; fi
        )
        (
          cd regenerated
          # compiler/ghc.mk uses CPP with RAWCPP_FLAGS=-undef -traditional.
          # This grammar has only its three source-location macros; no target
          # feature facts or generated platform header are fabricated here.
          ${tools.gcc}/bin/gcc -E -undef -traditional -P -x c \
            compiler/parser/Parser.y.pp > compiler/parser/Parser.y
          normalize() {
            ${tools.grep}/bin/grep -v -E \
              -e '^[[:space:]]*$' \
              -e '^\{-# LINE [0-9]+ "[^"]*" #-\}$' \
              -e '^# [0-9]+ "[^"]*"( [0-9]+)*$' "$1"
          }
          count=0
          while IFS="$(printf '\t')" read -r grammar generated; do
            case "$grammar" in *.y.pp) grammar=''${grammar%.pp} ;; esac
            ${tools.coreutils}/bin/timeout 120 ${package}/bin/happy -agc --strict \
              "$grammar" -o"$generated" >&2
            normalize "$generated" > regenerated.norm
            normalize "../expected/$generated" > shipped.norm
            ${tools.diffutils}/bin/diff -u shipped.norm regenerated.norm >&2
            printf 'Happy1.18.6 strict source agreement: %s\n' "$generated" >&2
            count=$((count + 1))
          done < ../parsers.tsv
          test "$count" = 6
        )
        printf '%s\n' happy-native-ghc74-parsers-ok >&2
      )
    '';
  }
)
