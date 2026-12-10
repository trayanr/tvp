# Haskell bootstrap attribution

Credit for the reference Haskell bootstrap design, build recipes and compatibility
work goes to **Andrea Bedini**, author of
[andreabedini/ghc-bootstrap](https://github.com/andreabedini/ghc-bootstrap).

The reference revision reviewed for TVP is
[`5ae701d7bc208637aee225dfd11d606718cf218c`](https://github.com/andreabedini/ghc-bootstrap/tree/5ae701d7bc208637aee225dfd11d606718cf218c).
Its [package graph](https://github.com/andreabedini/ghc-bootstrap/blob/5ae701d7bc208637aee225dfd11d606718cf218c/default.nix)
and [GHC 6.2.2 stages](https://github.com/andreabedini/ghc-bootstrap/blob/5ae701d7bc208637aee225dfd11d606718cf218c/ghc622/default.nix)
describe the Hugs → MicroHs → GHC source bootstrap and subsequent compiler ladder.

Bedini's original scripts, Nix expressions, shims and documentation use the
BSD 3-Clause license, retained verbatim in [COPYING.ghc-bootstrap](COPYING.ghc-bootstrap).
Upstream-derived patches and files retain their respective projects' licenses;
see the reference project's
[license inventory](https://github.com/andreabedini/ghc-bootstrap/blob/5ae701d7bc208637aee225dfd11d606718cf218c/README.md#licence).
Adapted files must retain their applicable notices and identify the upstream
path, revision and TVP-specific changes.

TVP's current [GHC construction recipe](../../pkgs/compilers/ghc-bootstrap/README.md)
and [MicroHs recipe](../../pkgs/runtimes/microhs-bootstrap/README.md) remain with
their package families. Porting coverage and validation belong to each package's
recipe and CI evidence.
