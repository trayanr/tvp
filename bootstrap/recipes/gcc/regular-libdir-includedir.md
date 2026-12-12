# Verified GCC layout patch

`regular-libdir-includedir.patch` retains the normalized patch already pinned
by the source bootstrap. Its original source is John Ericson's
[2025-07-17 GCC patch](https://inbox.sourceware.org/gcc-patches/20250717174911.1536129-1-git@JohnEricson.me/raw).
The GCC changes retain their GPL-3.0-or-later license, recorded in
`bootstrap/provenance.json`; the license is in `bootstrap/COPYING.GPL3`.

The normalized diff is 6,658 bytes, SHA256
`0a7eebbe0d4523b1ffdba1b349ee29bf9556fe0bf06f01aa8af02a11e6b09309`
(`sha256-Cn7rvg1FI7H/26GzSe4pv5VW/gvwbwGqivAqEeawkwk=`).
The official `/raw` response is a 15,957-byte mbox email, SHA256
`ba73c30305b417a6528d234b4623b7cdc4c73ca64a7e52bed98bbc4985f57bc4`.
All twenty diff hunks across the four target files match byte for byte,
including numeric ranges and every context/add/remove line. Only mail/git
headers and the trailing scope text on hunk headers differ.

CI462 rejected the mbox against the normalized-diff hash before package
compilation. The four source constructors now fetch the committed normalized
file through their existing fixed-output source factory. The name and flat
hash remain unchanged, preserving the patch output and dependent production
output identities. The original source URL/hash remain in both provenance
manifests. No patch hunk or compiler assertion is changed.
