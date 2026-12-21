# SOURCE imports and orphan dependency metadata

This small authored regression exercises GHC issue #14128. `OrphanBridge`
imports the orphan `Eq Token` instance from `OrphanInstance.hs-boot`.
`OrphanInstance` imports that bridge, so its transitive imported orphan set
contains itself. Its installed compiler must remove that self-reference when
writing `OrphanInstance.hi`; importing the completed interface from `Main`
must retain the renamer's dependency assertion and succeed.

The installed check compiles the complete graph from clean authored sources,
runs both positive and negative instance resolutions across the SOURCE import,
and inspects both interfaces. The bridge must still depend on the orphan
instance; the instance's own dependency list must exclude itself. Commands are
bounded and belong to the existing GHC8.0 provider and GHC8.8 consumer tooling
suites, rather than a full upstream regression run.
