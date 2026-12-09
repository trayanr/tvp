{ package, context, ... }:
let
  tools = package.specification.base.tools;
in
context.mkSuite {
  inherit package;
  tests = {
    language = {
      script = ''
        printf '%s\n' 'microhs language: installed version' >&2
        test "$(${package}/bin/mhs --numeric-version)" = '${package.version}'
        cp ${./language.hs} Main.hs
        cp ${./time.hs} TimeChecks.hs
        cp ${./data.hs} DataChecks.hs
        cp ${./tuple.hs} TupleChecks.hs
        cp ${./quantified.hs} QuantifiedChecks.hs
        cp ${./applicative.hs} ApplicativeChecks.hs
        cp ${./records.hs} RecordChecks.hs
        cp ${./record-types.hs} RecordTypes.hs
        printf '%s\n' 'microhs language: compile combinator image' >&2
        ${package}/bin/mhs -a -i${package}/cpphscompat Main -olanguage.comb >&2
        printf '%s\n' 'microhs language: execute serialized image' >&2
        test "$(${package}/bin/mhseval +RTS -rlanguage.comb -RTS)" = language-ok
        printf '%s\n' 'microhs language: execute compiler runner' >&2
        ${package}/bin/mhs -a -i${package}/cpphscompat -r Main
        printf '%s\n' 'microhs language: reject invalid quantified evidence' >&2
        cp ${./quantified-reject.hs} QuantifiedReject.hs
        if ${package}/bin/mhs -a QuantifiedReject -oreject.comb >reject.stdout 2>reject.log; then
          printf '%s\n' 'accepted a conditional instance as an unconditional forall' >&2
          exit 1
        fi
        case "$(cat reject.log)" in
          *'no instance for ('*) ;;
          *) cat reject.log >&2; exit 1 ;;
        esac
        printf '%s\n' 'microhs language: reject escaped proof assumptions' >&2
        cp ${./quantified-scope.hs} QuantifiedScope.hs
        if ${package}/bin/mhs -a QuantifiedScope -oscope.comb >scope.stdout 2>scope.log; then
          printf '%s\n' 'a proof-local Show assumption escaped its implication' >&2
          exit 1
        fi
        case "$(cat scope.log)" in
          *'no instance for ('*) ;;
          *) cat scope.log >&2; exit 1 ;;
        esac
      '';
      expected = "language-ok";
    };
    native = {
      tools = [
        tools.gcc
        tools.python
      ];
      script = ''
        cp ${./native.hsc} Main.hsc
        cp ${./bytestring.hs} ByteStringChecks.hs
        cp ${./process.hs} ProcessChecks.hs
        cp ${./storable.hs} StorableChecks.hs
        cp ${./seek.hs} SeekChecks.hs
        cp ${./allocation-cleanup.hs} AllocationCleanupChecks.hs
        cp ${./signals.hs} SignalChecks.hs
        cp ${./block-io.hs} BlockIOChecks.hs
        cp ${./cleanup-probe.h} cleanup-probe.h
        cp ${./cleanup-probe.c} cleanup-probe.c
        ${tools.gcc}/bin/gcc -Wall -O2 -c cleanup-probe.c -o cleanup-probe.o
        ${package}/bin/mhs -a -XCPP -D_GNU_SOURCE -DTVP_ANSWER=42 \
          -optc -I. -optc -include -optc cleanup-probe.h \
          -optl "$PWD/cleanup-probe.o" -optl -Wl,--wrap=free Main -onative >&2
        ./native
        printf '%s\n' 'microhs block IO: native partial pipe reads and raw bytes' >&2
        ${tools.python}/bin/python3 -B ${./block-io-driver.py} ./native
        printf '%s\n' 'microhs signals: native callback and lifecycle checks' >&2
        test "$(${tools.coreutils}/bin/timeout 45 ./native signal-checks)" = signals-ok
        ${tools.python}/bin/python3 -B ${./signals-driver.py} ./native
        printf '%s\n' 'microhs process: forward decoded failure through exitWith' >&2
        status=0
        ./native process-forward >process-forward.stdout 2>process-forward.stderr || status=$?
        test "$status" = 7
        test ! -s process-forward.stdout
        test ! -s process-forward.stderr
        signal=$(./native process-signal)
        storable_facts=$(./native storable-facts)
        seek_facts=$(./native seek-facts)
        block_io_facts=$(./native block-io-facts)
        printf '%s\n' 'microhs seek: native pipe uses genuine nonseekable errors' >&2
        printf x | ${tools.coreutils}/bin/timeout 15 ./native seek-pipe
        mkdir process-serialized
        cp ${./process.hs} process-serialized/ProcessChecks.hs
        cp ${./storable.hs} process-serialized/StorableChecks.hs
        cp ${./seek.hs} process-serialized/SeekChecks.hs
        cp ${./signals.hs} process-serialized/SignalChecks.hs
        cp ${./block-io.hs} process-serialized/BlockIOChecks.hs
        cp ${./process-serialized.hs} process-serialized/Main.hs
        printf '%s\n' 'microhs process/storable/seek/block-IO: registered wrappers in serialized runtime' >&2
        (
          cd process-serialized
          ${package}/bin/mhs -a Main -oprocess.comb >&2
          ${package}/bin/mhseval +RTS -rprocess.comb -RTS "$signal" "$storable_facts" "$seek_facts" "$block_io_facts"
          printf '%s\n' 'microhs block IO: serialized partial pipe reads and raw bytes' >&2
          ${tools.python}/bin/python3 -B ${./block-io-driver.py} ${package}/bin/mhseval +RTS -rprocess.comb -RTS
          printf x | ${tools.coreutils}/bin/timeout 15 ${package}/bin/mhseval +RTS -rprocess.comb -RTS seek-pipe
          printf '%s\n' 'microhs signals: registered callback interfaces in serialized runtime' >&2
          test "$(${tools.coreutils}/bin/timeout 45 ${package}/bin/mhseval +RTS -rprocess.comb -RTS signal-checks)" = signals-ok
          ${tools.python}/bin/python3 -B ${./signals-driver.py} ${package}/bin/mhseval +RTS -rprocess.comb -RTS
        )
        ${tools.coreutils}/bin/mkfifo bytestring.input.pipe bytestring.ack
        (
          exec 3>bytestring.input.pipe
          printf x >&3
          read -r acknowledgement <bytestring.ack
          test "$acknowledgement" = ok
        ) &
        producer=$!
        trap 'kill "$producer" 2>/dev/null || true' EXIT
        ${tools.coreutils}/bin/timeout 15 ./native bytestring-pipe <bytestring.input.pipe
        wait "$producer"
        trap - EXIT
      '';
      expected = "42";
    };
    fixedpoint = {
      tools = [ tools.diffutils ];
      script = ''
        cd ${package}
        ${package}/bin/mhs -a -i -imhs -isrc -ilib MicroHs.Main -o"$TMPDIR/gen3.c" >&2
        ${tools.diffutils}/bin/cmp generated/gen2.c "$TMPDIR/gen3.c"
        printf fixedpoint-ok
      '';
      expected = "fixedpoint-ok";
    };
  };
}
