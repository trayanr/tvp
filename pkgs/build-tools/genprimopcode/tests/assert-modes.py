"""Check source-calculated outputs of the installed generator's complete CLI."""
from pathlib import Path

expected = {
    'data-decl': 'data PrimOp\n   = AddOp\n   | NegOp\n   | EqOp\n   | PairOp\n   | SeqOp\n',
    'primop-list': '   [AddOp\n   , NegOp\n   , EqOp\n   , PairOp\n   , SeqOp\n   ]\n',
    'primop-tag': '''maxPrimOpTag = 5 :: Int
tagOf_PrimOp AddOp = _ILIT(1) :: FastInt
tagOf_PrimOp NegOp = _ILIT(2) :: FastInt
tagOf_PrimOp EqOp = _ILIT(3) :: FastInt
tagOf_PrimOp PairOp = _ILIT(4) :: FastInt
tagOf_PrimOp SeqOp = _ILIT(5) :: FastInt
''',
    'has-side-effects': 'primOpHasSideEffects PairOp = True\nprimOpHasSideEffects other = False\n',
    'out-of-line': 'primOpOutOfLine PairOp = True\nprimOpOutOfLine other = False\n',
    'commutable': 'commutableOp AddOp = True\ncommutableOp other = False\n',
    'needs-wrapper': 'primOpNeedsWrapper PairOp = True\nprimOpNeedsWrapper other = False\n',
    'can-fail': 'primOpCanFail NegOp = True\nprimOpCanFail other = False\n',
    'strictness': 'primOpStrictness AddOp = strictAdd\nprimOpStrictness other = defaultStrict\n',
    'usage': 'primOpUsg AddOp = singleUse\nprimOpUsg other = defaultUse\n',
    'primop-primop-info': '''primOpInfo AddOp = mkDyadic FSLIT("+#") intPrimTy
primOpInfo NegOp = mkMonadic FSLIT("negateInt#") intPrimTy
primOpInfo EqOp = mkCompare FSLIT("==#") intPrimTy
primOpInfo PairOp = mkGenPrimOp FSLIT("pair#")  [alphaTyVar, deltaTyVar] [alphaTy, mkStatePrimTy deltaTy] ((mkTupleTy Unboxed 2 [mkStatePrimTy deltaTy, alphaTy]))
primOpInfo SeqOp = mkGenPrimOp FSLIT("seq#")  [alphaTyVar] [alphaTy] (alphaTy)
''',
    'make-haskell-wrappers': '''{-# OPTIONS -fno-implicit-prelude #-}
module GHC.PrimopWrappers where
import qualified GHC.Prim
{-# NOINLINE (+#) #-}
(+#) a1 a2 = (GHC.Prim.+#) a1 a2
{-# NOINLINE negateInt# #-}
negateInt# a1 = (GHC.Prim.negateInt#) a1
{-# NOINLINE (==#) #-}
(==#) a1 a2 = (GHC.Prim.==#) a1 a2
{-# NOINLINE pair# #-}
pair# a1 a2 = (GHC.Prim.pair#) a1 a2
''',
}
for mode, output in expected.items():
    actual = Path(mode + '.out').read_text()
    assert actual == output, (mode, actual, output)

latex = Path('make-latex-doc.out').read_text()
assert latex.count('\\primopdefaults{') == 1
assert latex.count('\\primopsection{') == 1
assert latex.count('\\primopdesc{') == 5
assert latex.startswith(r'\primopdefaults{\primoptions{Has no side effects.}{Implemented in line.}{Not commutable.}{Needs no wrapper.}{Cannot fail.}{defaultStrict}{defaultUse}}' + '\n')
assert r'\primopsection{TVP\_\#\&}{Nested {section braces} and \texttt{verbatim}.}' in latex
assert r'\primopdesc{AddOp}{+\#}{zpzh}{Dyadic}{Int\# -> Int\# -> Int\#}{Intzh -> Intzh -> Intzh}{Add {nested} values.}{\primoptions{}{}{Commutable.}{}{}{strictAdd}{singleUse}}' in latex
assert r'{\%forall a s . a -> Statezh s -> Z2H (Statezh s) a}' in latex
assert r' -> (\# State\# s,a \#)}' in latex
assert latex.endswith('\n')
print('genprimopcode-modes-ok')
