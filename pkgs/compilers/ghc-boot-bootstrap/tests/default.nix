{ package, context, ... }:
let
  spec = package.specification;
  tools = spec.base.tools;
  layout = spec.sourceLayout;
  ghc = "${package}/${layout.executable}";
  ghcPkg = "${package}/${layout.packageManager}";
  database = "${package}/${layout.packageDatabase}";
  library = "${package}/${layout.parsecLibraryDirectory}";
  environment = ''
    export LC_ALL=C LANG=C TZ=UTC0
  '';
in
context.mkSuite {
  inherit package;
  tests = {
    interfaces = {
      tools = [
        tools.grep
        tools.binutils
      ];
      script = environment + ''
        test "$(${ghc} --numeric-version)" = '6.2.2'
        test "$(${ghcPkg} --version)" = 'GHC package manager version 6.2.2'
        ${ghcPkg} -l > packages.txt
        for name in base haskell98 rts parsec; do
          ${tools.grep}/bin/grep -w "$name" packages.txt >&2
        done
        test "$(${ghcPkg} -L)" = 'parsec'
        test "$(${ghcPkg} -s parsec --field import_dirs)" = '${library}'
        test "$(${ghcPkg} -s parsec --field library_dirs)" = '${library}'
        test "$(${ghcPkg} -s parsec --field hs_libraries)" = 'HSparsec'
        ${ghcPkg} -s parsec > parsec.conf
        ${tools.grep}/bin/grep -F '${package}/' parsec.conf >&2
        test "$(wc -l < ${package}/${layout.moduleManifest})" = 10
        test "$(${tools.binutils}/bin/ar t ${package}/${layout.parsecArchive} | wc -l)" = 10
        while IFS= read -r source; do
          stem=${library}/"''${source%.hs}"
          test -s "$stem.hi"
          ${ghc} --show-iface "$stem.hi" > module.iface
          module=$(printf '%s\n' "''${source%.hs}" | tr / .)
          ${tools.grep}/bin/grep -F "$module" module.iface >&2
        done < ${package}/${layout.moduleManifest}
        printf '%s\n' ghc-boot-interfaces-ok
      '';
      expected = "ghc-boot-interfaces-ok";
    };
    database = {
      tools = [
        tools.grep
        tools.sed
        tools.diffutils
        tools.binutils
      ];
      script = environment + ''
        cp ${database} original.conf
        cp ${database} local.conf
        chmod u+w local.conf
        mkdir local-library
        cp -a ${library}/. local-library/
        chmod -R u+w local-library
        ${ghcPkg} -s parsec > registration.conf
        ${tools.sed}/bin/sed \
          -e 's/"parsec"/"tvp-parsec-copy"/' \
          -e 's@${library}@'"$PWD/local-library"'@g' \
          registration.conf > local-package.conf
        ${ghcPkg} -f "$PWD/local.conf" -a -g -i local-package.conf >&2
        ${ghcPkg} -f "$PWD/local.conf" -L > local-list.txt
        ${tools.grep}/bin/grep -w tvp-parsec-copy local-list.txt >&2
        ${tools.binutils}/bin/readelf -h local-library/HSparsec.o > ghci-object.txt
        ${tools.grep}/bin/grep -E 'Type:[[:space:]]+REL' ghci-object.txt >&2
        ${ghcPkg} -f "$PWD/local.conf" -u -i local-package.conf >&2
        ${ghcPkg} -f "$PWD/local.conf" -r tvp-parsec-copy >&2
        test "$(${ghcPkg} -f "$PWD/local.conf" -L)" = 'parsec'
        ${package}/${layout.nativePackageManager} -f "$PWD/local.conf" -s parsec > local-parsec.conf
        ${tools.diffutils}/bin/cmp registration.conf local-parsec.conf >&2
        ${tools.diffutils}/bin/cmp original.conf ${database} >&2
        test ! -e ${library}/HSparsec.o
        printf '%s\n' ghc-boot-database-ok
      '';
      expected = "ghc-boot-database-ok";
    };
    parsec = {
      script = environment + ''
        cp ${./ParsecConsumer.hs} Main.hs
        ${ghc} +RTS -K50M -RTS --make -O -fglasgow-exts -package parsec Main.hs -o consumer >&2
        test -s Main.hi
        test -x consumer
        ./consumer
      '';
      expected = "ghc-boot-parsec-ok";
    };
  };
}
