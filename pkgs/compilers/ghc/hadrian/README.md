# Offline Hadrian construction

The GHC 9.12.4 build uses Andrea Bedini's unchanged
[`ghc912/plan-bootstrap-9_4_8.json`](https://github.com/andreabedini/ghc-bootstrap/blob/5ae701d7bc208637aee225dfd11d606718cf218c/ghc912/plan-bootstrap-9_4_8.json)
from the pinned `ghc-bootstrap` reference. The applicable notice is retained in
[`COPYING.ghc-bootstrap`](../../../../bootstrap/haskell/COPYING.ghc-bootstrap).

The plan fixes the GHC 9.4.8 boot package versions and the Hadrian dependency
order. Nix fetches the 25 Hackage release archives and their 25 exact Cabal
revisions by SHA-256. Hadrian's official `bootstrap.py --bootstrap-sources`
then verifies and consumes the staged inputs without network access. The three
local components come from the verified GHC 9.12.4 source archive.

The GHC 9.14.2 build uses the unchanged `plan-bootstrap-9_12_4.json` from its
official source archive. Its 28 builtin package versions match the verified
GHC 9.12.4 installation. The same staging procedure supplies the 16 pinned
Hackage archives and their 16 Cabal revisions.
