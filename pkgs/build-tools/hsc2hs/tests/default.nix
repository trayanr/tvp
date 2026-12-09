{ package, context, ... }:
let
  dependencies = package.tvp.declaredDependencies;
  microhs = dependencies.microhs;
  cpphs = dependencies.cpphs;
  tools = package.specification.base.tools;
  hsc2hs = "${package}/bin/hsc2hs";
  native = "${package}/libexec/hsc2hs-bin";
  template = "${package}/${package.specification.sourceLayout.templateDirectory}/template-hsc.h";
  emit = "MHSCPPHS=${cpphs}/bin/cpphs ${microhs}/bin/mhs -z -a -XCPP -I. -i -i. -i${microhs}/lib Main -oconsumer.c";
  link = extra: ''
    ${tools.gcc}/bin/gcc -Wall -O3 -I. -I${microhs}/src/runtime -I${microhs}/src/runtime/unix \
      ${microhs}/src/runtime/main.c ${microhs}/src/runtime/eval.c consumer.c ${extra} -lm -o consumer
  '';
in
context.mkSuite {
  inherit package;
  tests = {
    abi = {
      tools = [ microhs ];
      script = ''
        cp ${./abi.h} abi.h
        cp ${./abi.hsc} Abi.hsc
        printf '%s\n' 'hsc2hs: generate ABI through installed default compiler/template/header providers' >&2
        ${hsc2hs} --cflag=-I. --output=Abi.hs Abi.hsc
        cp ${./abi-main.hs} Main.hs
        ${emit} >&2
        ${link ""}
        ./consumer
        cp ${./template-override.hsc} TemplateOverride.hsc
        cp '${template}' CustomTemplate.h
        chmod u+w CustomTemplate.h
        printf '%s\n' '#define TVP_TEMPLATE_MARKER 73' >> CustomTemplate.h
        printf '%s\n' 'hsc2hs: explicit template flags override executable-relative default' >&2
        ${hsc2hs} --template "$PWD/CustomTemplate.h" -oTemplateOverride.hs TemplateOverride.hsc
        case "$(cat TemplateOverride.hs)" in
          *'value = 73'*) ;;
          *) printf '%s\n' 'explicit template override was ignored' >&2; exit 1 ;;
        esac
        ${native} -t"$PWD/CustomTemplate.h" -oTemplateAgain.hs TemplateOverride.hsc
        case "$(cat TemplateAgain.hs)" in
          *'value = 73'*) ;;
          *) printf '%s\n' 'native attached template override was ignored' >&2; exit 1 ;;
        esac
      '';
      expected = "hsc2hs-abi-ok";
    };
    generation = {
      tools = [
        microhs
        tools.diffutils
        tools.python
      ];
      script = ''
        cp ${./forced.h} forced.h
        cp ${./generation.hsc} Generation.hsc
        cat > cc-helper <<'SH'
        #!${tools.bash}/bin/bash
        printf '%s\n' cc >> roles.log
        exec ${tools.gcc}/bin/gcc "$@"
        SH
        cat > ld-helper <<'SH'
        #!${tools.bash}/bin/bash
        printf '%s\n' ld >> roles.log
        exec ${tools.gcc}/bin/gcc "$@"
        SH
        chmod +x cc-helper ld-helper
        printf '%s\n' 'hsc2hs: honor declared compiler/linker roles and flags; emit actual C/H/HS' >&2
        ${hsc2hs} -c"$PWD/cc-helper" -l "$PWD/ld-helper" \
          --cflag=-I${microhs}/src/runtime --cflag=-I. --cflag=-DTVP_CFLAG=11 \
          --lflag=-lm --include=forced.h --define=TVP_C_ADDITION=8 -DTVP_SWITCH=1 \
          --verbose -oGenerated.hs Generation.hsc 2> generation.log
        cat generation.log >&2
        case "$(cat generation.log)" in
          *'Executing:'*'cc-helper'*'Executing:'*'ld-helper'*) ;;
          *) printf '%s\n' 'verbose output omitted compiler/linker execution' >&2; exit 1 ;;
        esac
        printf 'cc\nld\n' > expected-roles.log
        ${tools.diffutils}/bin/cmp roles.log expected-roles.log
        test -s Generated.hs
        test -s Generated_hsc.h
        test -s Generated_hsc.c
        ${tools.python}/bin/python3 -B - <<'PY'
        from pathlib import Path
        source = Path("Generation.hsc").read_bytes().decode("utf-8")
        generated = Path("Generated.hs").read_bytes().decode("utf-8")
        preserved = [line for line in source.splitlines()
                     if line.startswith("-- UTF-8 round trip:")
                     or line.startswith("unicodeAndEscapes = ")]
        assert len(preserved) == 2, "missing UTF-8 and escape fixture"
        for line in preserved:
            assert line in generated, "hsc2hs changed authored UTF-8 or escape text"
        PY
        cp ${./generation-main.hs} Main.hs
        ${emit} >&2
        ${link "Generated_hsc.c"}
        ./consumer
        cp ${./inline-probe.c} InlineProbe.c
        for dialect in gnu89 gnu11; do
          printf '%s\n' "hsc2hs: qualify generated C/header linkage under $dialect" >&2
          ${tools.gcc}/bin/gcc -std="$dialect" -Wall -O3 -I. -I${microhs}/src/runtime \
            InlineProbe.c Generated_hsc.c -lm -o "inline-$dialect"
          "./inline-$dialect"
        done
      '';
      expected = "hsc2hs-generation-ok";
    };
    failures = {
      script = ''
        test "$(${hsc2hs} --version)" = 'hsc2hs version ${package.version}'
        ${hsc2hs} --help > help.txt
        for option in --output --template --cc --ld --cflag --lflag --include --define --no-compile --verbose --help --version; do
          case "$(cat help.txt)" in
            *"$option"*) ;;
            *) printf '%s\n' "installed hsc2hs omits $option" >&2; exit 1 ;;
          esac
        done
        expect_status() {
          expected=$1
          shift
          status=0
          "$@" > child.stdout 2> child.stderr || status=$?
          if test "$status" != "$expected"; then
            cat child.stdout child.stderr >&2
            printf '%s\n' "expected status $expected, got $status" >&2
            exit 1
          fi
        }
        cat > cc-fail <<'SH'
        #!${tools.bash}/bin/bash
        printf invoked > forbidden-invocation
        exit 7
        SH
        cat > ld-fail <<'SH'
        #!${tools.bash}/bin/bash
        exit 11
        SH
        chmod +x cc-fail ld-fail
        cp ${./plain.hsc} Plain.hsc
        printf '%s\n' 'hsc2hs: no-compile emits C without invoking selected compiler or linker' >&2
        ${hsc2hs} --no-compile --cc="$PWD/cc-fail" --ld="$PWD/ld-fail" -oNoCompile.hs Plain.hsc
        test -s NoCompile_hsc_make.c
        test ! -e forbidden-invocation
        test ! -e NoCompile.hs
        printf '%s\n' 'hsc2hs: preserve exact compiler failure status' >&2
        expect_status 7 ${hsc2hs} --cc="$PWD/cc-fail" -oCompilerFailure.hs Plain.hsc
        test -f forbidden-invocation
        test ! -e CompilerFailure.hs
        printf '%s\n' 'hsc2hs: preserve exact linker failure status while keeping default compiler/header' >&2
        expect_status 11 ${hsc2hs} --ld "$PWD/ld-fail" -oLinkerFailure.hs Plain.hsc
        test ! -e LinkerFailure.hs
        cp ${./program-failure.hsc} ProgramFailure.hsc
        printf '%s\n' 'hsc2hs: preserve exact generated-program failure status' >&2
        expect_status 13 ${hsc2hs} -oProgramFailure.hs ProgramFailure.hsc
        cp ${./bad.hsc} Bad.hsc
        printf '%s\n' 'hsc2hs: retain original source position and parser failure' >&2
        expect_status 1 ${hsc2hs} Bad.hsc
        case "$(cat child.stderr)" in
          *"Bad.hsc:3: '}' expected"*) ;;
          *) cat child.stderr >&2; exit 1 ;;
        esac
        printf '%s\n' 'hsc2hs: multiple source files and argument terminator retain defaults' >&2
        cp ${./plain.hsc} First.hsc
        cp ${./plain.hsc} Second.hsc
        ${hsc2hs} First.hsc Second.hsc
        test -s First.hs
        test -s Second.hs
        cp ${./plain.hsc} ./-cNotACompiler.hsc
        ${hsc2hs} -oDash.hs -- -cNotACompiler.hsc
        test -s Dash.hs
        printf '%s\n' hsc2hs-failures-ok
      '';
      expected = "hsc2hs-failures-ok";
    };
  };
}
