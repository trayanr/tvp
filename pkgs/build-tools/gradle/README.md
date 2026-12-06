# Gradle distribution

This family installs the complete official `-all` distribution. It is an explicit
binary/bytecode bootstrap seed: including upstream's source documentation does
not establish a source-built Gradle or a locked source dependency repository.
The `blob` declaration retains that separate `gradle-from-source` requirement.

## Procedure and runtime

Gradle 9.3.1 and 9.9.3 have the same distribution layout. The complete `bin`,
`lib`, `init.d`, `docs`, `src` and licence trees, plus the original verified ZIP,
are installed before the artifact split. Bundled bytecode and native libraries
are neither stripped nor rewritten. Launcher rendering and Unix interpreter
adaptation happen only after the split.

The owned wrapper supplies TVP JDK 21, Coreutils, Findutils and Sed, then executes
the upstream Unix launcher. This retains its CLI entrypoint, instrumentation
agent, JVM defaults and quoted `JAVA_OPTS`/`GRADLE_OPTS` handling. JDK 21 is within
both releases' supported runtime range. Other compilation/test toolchains and
external SDKs remain build-project selections.

The bundled Linux x86_64 native terminal integrations require distinct ncurses 5
and 6 SONAMEs, including `libtinfo`. Gradle selects TVP's separately selectable
`termlib` ncurses profiles for those ABIs and the declared GCC runtime through
its native loader search path. The default monolithic ncurses packages retain
their existing ABI. No host-installed terminal libraries are assumed.

## Feature and compatibility matrix

| Interface | Coverage |
| --- | --- |
| Groovy and Kotlin DSLs | Complete upstream compiler/runtime and DSL JARs are retained. |
| JVM plugins | Java, application, Java library/platform/test fixtures, Groovy, Scala, Ant/ANTLR, Javadoc, JaCoCo, WAR/EAR and distribution plugins remain bundled. External compiler/framework dependencies are selected by each project. |
| Tooling and IDE integration | Tooling API, TestKit, IDE and native-build integrations remain installed. External Apple/Android SDKs and native compilers are separate project inputs. |
| Repository transports and publishing | Bundled Maven, Ivy, HTTP cache, SFTP, S3, GCS, signing and Git/SSH integrations are preserved. Credentials, servers and third-party plugins remain user configuration. |
| Native services | All bundled native-platform and file-watcher JARs are retained. Linux x86_64 JNI loading is checked explicitly, including both ncurses ABIs. Other host platforms are outside this package's platform declaration. |
| Wrapper | The complete verified archive is retained and can seed the upstream wrapper cache offline. Tests generate the exact effective version and preserve upstream SHA-256 verification. |
| Documentation and source | The full `-all` documentation, source tree, notices and licences remain available. |

Installed checks cover the exact version, full archive identity and provider
interface, JVM option handling, native library loading, an offline Java project,
the checksum-verified offline wrapper, and helper safety. Offline mode is a test
setting, not a package restriction. These checks do not claim live repository
authentication, every external plugin/SDK, or full upstream regression coverage.
