{
  tvp,
  lib,
  base,
  src,
  version,
  gmp,
  acl,
  attr,
  openssl,
  timezoneData,
  singleBinary ? null,
  doCheck ? true,
}:
final:
let
  inherit (tvp.builder.forBase final.base) steps outputs tools;
  command = steps.command { environment = final.environment; };
  checkpoint = "nix-support/coreutils-build-tree";
  elfDirectories = [
    "bin"
    "libexec"
  ];
  configureFlags = [
    "--enable-option-checking=fatal"
    "--enable-nls"
    "--with-libgmp"
    "--enable-acl"
    "--enable-xattr"
    "--with-openssl=auto-gpl-compat"
    "--without-selinux"
    "--without-systemd"
    "--without-wtmpdb"
    "--disable-libcap"
    "--without-libsmack"
    "--enable-install-program=${lib.concatStringsSep "," final.installedInterface.extraPrograms}"
  ]
  ++ lib.optional (
    final.buildFeatures.singleBinary != null
  ) "--enable-single-binary=${final.buildFeatures.singleBinary}";
  patchShells =
    paths:
    steps.shebangs {
      name = "coreutils.source-shells";
      inherit paths;
      names = [
        "sh"
        "bash"
      ];
      interpreter = "${final.bash}/bin/bash";
    };
in
{
  pname = "coreutils";
  # The compiled prefix and final output prefix must have equal width.
  artifactName = "${final.pname}-${final.version}";
  inherit
    base
    src
    version
    timezoneData
    doCheck
    ;
  inherit (tools) bash coreutils;
  editableFeatures = [ "singleBinary" ];
  buildFeatures = {
    inherit singleBinary;
    nls = true;
    acl = true;
    xattr = true;
    gmp = true;
    openssl = true;
  };
  installedInterface.extraPrograms = [
    "arch"
    "hostname"
    "kill"
    "uptime"
  ];
  tvp.features = final.buildFeatures;
  environment = {
    tools = with tools; [
      gnumake
      sed
      grep
      gawk
      diffutils
      findutils
      perl
      python
      xz
    ];
    libraries = [
      gmp
      acl
      attr
      openssl
    ];
  };
  runtime = {
    libraries = final.environment.libraries;
    # sort can load libcrypto for --random-sort without a DT_NEEDED entry.
    dlopenDirectories = [ "${openssl}/lib" ];
  };
  plan = steps.sequence [
    (steps.unpack { src = final.src; })
    (steps.prepareAutotools { name = "coreutils.prepare"; })
    (patchShells [ "build-aux" ])
    (command "coreutils.configure" ''
      export CONFIG_SHELL=${final.bash}/bin/bash SHELL=${final.bash}/bin/bash FORCE_UNSAFE_CONFIGURE=1
      ./configure --prefix="$out" ${lib.escapeShellArgs configureFlags}
      grep '^#define ENABLE_NLS 1' lib/config.h
      grep '^#define USE_ACL 1' lib/config.h
      grep '^#define USE_XATTR 1' lib/config.h
      grep '^#define HAVE_LIBGMP 1' lib/config.h
      grep '^#define HAVE_OPENSSL_SHA256 1' lib/config.h
    '')
    (command "coreutils.build" ''${tools.gnumake}/bin/make -j"$NIX_BUILD_CORES"'')
    (command "coreutils.install" ''
      ${tools.gnumake}/bin/make -j"$NIX_BUILD_CORES" install
      mkdir -p "$out/nix-support"
      cp "$TVP_SOURCE_ROOT/source-date-epoch" "$out/nix-support/source-date-epoch"
      cp lib/config.h "$out/nix-support/config.h"
      grep -Ex 'gt_cv_func_gnugettext[0-9]+_libc=yes' config.log > "$out/nix-support/gettext-libc"
    '')
    (
      (command "coreutils.save-build-tree" ''
        ${tools.python}/bin/python3 -B ${../../../lib/build-checkpoint.py} "$TVP_SOURCE_ROOT" "$out/${checkpoint}"
      '')
      // {
        tools = [ tools.python ];
      }
    )
    (steps.split "coreutils.finalize")
    (outputs.copyArtifacts { })
    {
      name = "coreutils.drop-build-tree";
      tools = [ final.coreutils ];
      run = ''${final.coreutils}/bin/rm -rf -- "$out/${checkpoint}"'';
    }
    {
      name = "coreutils.relocate";
      tools = [ tools.python ];
      run = ''${tools.python}/bin/python3 -B ${../owned-split-output.py} "$out" "$TVP_ARTIFACT_ROOT" '{}' ${../../../lib/installed-tree.py}'';
    }
    {
      name = "output.manuals";
      tools = [
        tools.gzip
        tools.findutils
      ];
      run = ''
        while IFS= read -r -d "" manual; do
          ${tools.gzip}/bin/gzip -n -9 "$manual"
        done < <(${tools.findutils}/bin/find "$out/share/man" -type f ! -name '*.gz' -print0)
        while IFS= read -r -d "" manual; do
          target=$(readlink "$manual")
          rm "$manual"
          ln -s "$target.gz" "$manual.gz"
        done < <(${tools.findutils}/bin/find "$out/share/man" -type l ! -name '*.gz' -print0)
      '';
    }
    (outputs.strip {
      paths = elfDirectories;
      elfKinds = [ "runtime" ];
    })
    (outputs.rpaths {
      inherit (final.runtime) libraries dlopenDirectories;
      paths = elfDirectories;
      elfKinds = [ "runtime" ];
    })
    (outputs.checkPaths {
      paths = elfDirectories;
      elfKinds = [ "runtime" ];
    })
  ];
  upstreamPlan = artifact: [
    (steps.restoreCheckpoint {
      name = "coreutils.restore-build-tree";
      checkpoint = "${artifact}/${checkpoint}";
    })
    (patchShells [ "tests" ])
  ];
  upstreamCheck =
    (command "coreutils.check" ''
      export TZDIR=${final.timezoneData}/share/zoneinfo
      "$CC" ${../../../lib/tests/filesystem-capabilities.c} -o .tvp-filesystem-probe
      ${tools.gnumake}/bin/make -j"$NIX_BUILD_CORES" check \
        SH_LOG_COMPILER="${tools.python}/bin/python3 -B ${../../../lib/tests/ordinary-test-runner.py} coreutils $PWD/.tvp-filesystem-probe ${final.bash}/bin/bash"
    '')
    // {
      enabled = final.doCheck;
    };
  meta = {
    description = "GNU coreutils utilities";
    license = lib.licenses.gpl3Plus;
    platforms = [ "x86_64-linux" ];
  };
}
