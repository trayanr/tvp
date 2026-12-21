# Native Happy 1.18.6

This complete source-era procedure builds Happy with the source-built GHC
6.12.3 compiler. GHC 7.4.2's six shipped generated parsers identify Happy
1.18.6, so this exact generator is a prerequisite for their authored-source
comparison. This release's own two generated compiler parsers also identify
1.18.6. They remain comparison data under `share/happy/generated-parsers/shipped`;
neither archived parser is compiled.

The official Hackage archive is 158,096 bytes with SHA256
`840c8fb6b9795faa4fae3c3bf3fb28ad403bc6891002dc703007870823b7cd60`.
The independently maintained all-cabal-hashes metadata records the same size
and digest. The archive owns the original Cabal description, `Setup.lhs`,
authored `Parser.ly` and `AttrGrammarParser.ly`, templates and BSD3 license.

Source-built Happy 1.19.5 regenerates both authored grammars before the first
native compile. The native generator then regenerates both grammars, builds
a second generator from those outputs and regenerates them again. Exact
comparison verifies the native fixed point. GHC 6.12's module builder predates
parallel module compilation; this ordered source bootstrap introduces no fixed
Make worker budget.

| Upstream feature or procedure choice | Installed behavior |
|---|---|
| `small_base` Cabal flag | Enabled through the compiler's actual base 4.2, array, containers and mtl packages. The obsolete monolithic base `<2.1` profile cannot coexist with GHC 6.12's installed ABI. |
| Ordinary, array, strict, monadic, multiple and partial parsers | Enabled |
| Parameterized rules and attribute grammars | Enabled |
| Portable, optimized GHC and coercion backends | Enabled |
| Ordinary and GLR debug runtimes | Enabled |
| GLR trees, semantic filtering and labels | Enabled |
| Developer grammar/LR/action/goto/lookahead diagnostics | Enabled with the native compiler's `DEBUG` build |
| Runtime templates | All thirteen files declared by `Setup.lhs`, plus portable `GLR_Lib-debug`, which the CLI supports but Setup omits |
| Manual and documentation sources | Man page, XML/CSS, original source, examples and test sources installed |
| Rendered HTML/PDF/DVI/PS documentation | Outstanding DocBook DTD/XSL and document-tool prerequisites #514/#515/#516 on Happy #501 |

Unlike 1.18.4, the original GLR templates are `.hs` files. The source also
already contains the qualified ordinary debug bindings and optimized GLR
primitive imports. Those earlier TVP adaptations are not reapplied.

Two narrow, exact source patches retain interfaces that are still missing:

- Developer diagnostics need the later upstream LR-item `Show` instances;
  their unused `System.IOExts` import is removed. GLR debug uses the real
  `System.IO` and `Text.PrettyPrint` interfaces instead of the obsolete
  `Pretty` module. The portable debug template remains available.
- The upstream EOF error repair fixed in Happy 1.18.7 is still absent here.
  It preserves the saved token opcode and reports an empty token suffix at
  EOF, retaining the grammar and meaningful parser-failure assertions.

Only that enumerated EOF delta belongs on copies of shipped ordinary parser
comparison files. Tables and semantic actions remain compared; comparison
copies never become compiler inputs. Exact GHC 7.4.2 parser regeneration is
an installed-check obligation, not a local runtime-pass claim.

Template preprocessing follows this archive's own `Setup.lhs`. Modern CPP
marker normalization follows Andrea Bedini's `ghc66/cpp-template.sh` at
`5ae701d7bc208637aee225dfd11d606718cf218c`; attribution and the reference BSD
license remain in `bootstrap/haskell`. The procedure uses no reference Nix
expression or Nixpkgs Haskell closure. Compilation and original data installation
precede the artifact split; finalization binds the installed data directory,
relocates the manual and audits runtime paths through declared providers.

Windows CHM/HxS tooling is outside this native GNU/Linux profile. No feature
is excluded because of build cost, worker capacity or recipe size. New native
outputs and their installed consumers require ordinary automatic catalogue CI.
