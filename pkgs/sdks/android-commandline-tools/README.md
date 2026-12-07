# Android command-line tools

This family installs the complete official Linux component distribution as an
explicit binary/bytecode bootstrap input. `android-sdk-from-source` remains the
separate source-build prerequisite. The same unpack/install procedure fits the
registered releases; release metadata and frontend capabilities are explicit
definition inputs.

| Release | Original files / JARs | SDK manager | Java baseline |
| --- | --- | --- | --- |
| 22.0 | 141 / 127 | Java `SdkManagerCli` | Java 21 classes are present |
| 23.0 | 139 / 125 | Android CLI compatibility frontend | Java 17 |
| 24.0 | 133 / 119 | Android CLI frontend with minimum-version and no-downgrade handling | Java 17 |

The declared JDK 21 supports all three eras. Version 24's Bouncy Castle 1.86
contains an explicitly marked multi-release Java 25 implementation; those
versioned entries are retained and are ignored normally by JDK 21. Every shipped
classpath JAR resolves to included libraries. No JAR, notice, library integration
or Java implementation is removed to reduce package size.

All eleven command interfaces are retained: `android`, `sdkmanager`, `avdmanager`,
`d8`, `r8`, `retrace`, `resourceshrinker`, `apkanalyzer`, `lint`, `screenshot2` and
`profgen`. These cover SDK/AVD management, DEX compilation and optimization,
resource shrinking, APK analysis, lint and its bundled checks, stack retracing,
device screenshots and profile generation. Upstream `JAVA_OPTS` and individual
tool option variables remain operative. The distribution is prebuilt, so there
are no source configure options or mutually exclusive build ABIs to select here.

Upstream's identical `android` downloader in 22/23/24 would fetch an unpinned
latest executable. Its replacement is the declared TVP Android CLI, retaining a
fixed provider and the original component path. Version 24 selects
`1.1.16919734`, satisfying its frontend's stated minimum `1.0.16500706` and
support for `LEGACY_SDKMANAGER=1` and `--no-downgrade`. The frontend's upstream
deprecation messages and option mappings remain intact, including its stated
changes to obsolete/proxy/license switches.

The artifact contains the complete pristine installed archive. After the split,
finalization adds SDK package metadata and the license, selects the pinned CLI,
and adapts host launchers. Their PATH explicitly supplies the selected JDK,
Coreutils, Gawk, Grep and Sed, including the Java-version guard's `awk` commands.
JAR and data bytes remain unchanged in both stages. Retained compilation
artifacts are reused when launcher runtime providers change.

SDK platforms, Build Tools, Platform Tools/ADB, NDKs and emulator/system images
are independently selected SDK components; devices and running ADB/emulator
services are external interfaces. Select this component in `tvp.android.mkSdk`
with the components needed by the application. Existing named profiles retain
their explicit component selections. Repository downloads, device sessions,
emulator execution and external project/plugin resolution are not claimed by
the offline installed smoke checks.

Automatic CI checks exact package revision, pinned CLI startup, host-independent
SDK-manager/Lint/D8 startup, full original archive inventory and byte
preservation, and the 24.0 frontend's package-file/argument translation. The
latter uses the frontend's supported `ANDROID_CLI_BIN` override for an offline
argument recorder, while the other checks execute the real pinned CLI and Java
tools. No full upstream suite is implied.
