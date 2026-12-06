# Cargo bootstrap distribution

This family is an explicit **binary bootstrap seed** from the official Rust
release distribution. Its `blob` reason, outstanding source-Cargo/source-Rust
bootstrap requirement, and binary provenance remain visible. Updating this seed
does not establish a source-built Cargo chain.

## Release inputs

The retained 1.97.1 definition continues using its original full Rust archive and
hash. Starting with 1.100.1, the source factory selects Rust's separately published
Cargo component. All 45 component files were compared byte for byte with the
Cargo subtree of the corresponding full Rust distribution. The same procedure
copies the complete `bin`, `etc` and `share` payload before the artifact split;
only the Rust installer's control manifest is excluded from the installed tree.
Host ELF adaptation and shebang handling remain after the split.

Cargo's internal crate/installer version is not its CLI release version. For
Rust 1.100.1 the internal version is 0.101.0, while the actual Cargo executable
reports 1.100.1. Both the component and parent Rust archive were checked against
the official channel manifest and published SHA-256 files.

## Feature and compatibility coverage

| Interface | Coverage |
| --- | --- |
| Cargo commands | The complete official executable is retained, including registry, build, vendor and credential commands. |
| Git, HTTP and TLS | Official vendored libgit2, libcurl and OpenSSL backends remain compiled in. No local configure feature is disabled. |
| Shell integration | Bash and Zsh completions are installed unchanged. |
| Manuals and licensing | Command manpages, README, Apache, MIT and third-party licence notices are installed unchanged. |
| CA trust | Upstream uses system certificates or user configuration such as `CARGO_HTTP_CAINFO`; the component does not ship a CA bundle or default config. |
| Compiler | The offline build check uses TVP's declared Rustc provider, currently 1.97.1. Rustc and its standard library are separately selected packages. |
| Host ABI | This source is for native x86_64 GNU/Linux. Cargo 1.100.1 requires at most GLIBC 2.17; the declared runtime provides 2.39 plus the selected GCC runtime. |
| Other Rust components | Clippy, rustfmt, compiler resources and Rust documentation are separate upstream components, not omitted Cargo payload. |

Installed checks cover the exact Cargo version, documentation/completions/licences
and reported transport backends, plus creating, compiling and running a tiny
project offline. Offline operation is a test setting, not a package restriction.
Network access, account credentials and user-selected external credential helpers
remain Cargo configuration; the tests do not claim a live registry/TLS exercise.
