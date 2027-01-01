# Internal native fixture adapter; deliberately not exported by lib/default.nix.
let
  template = builtins.readFile ./build-step-runner.sh;
  # Render only named template slots. Keep both modes byte-compatible with
  # previously cached runners, including indentation of the cleanup block.
  renderTemplate =
    slots:
    let
      keys = builtins.attrNames slots;
    in
    assert builtins.all (key: builtins.replaceStrings [ key ] [ "" ] template != template) keys;
    builtins.replaceStrings keys (map (key: slots.${key}) keys) template;

  sharedTemplate = renderTemplate {
    "@temporaryLocal@" = "";
    "@prepareTemporary@\n" = "";
    "@temporaryDirectory@" = "\${TMPDIR:-/tmp}";
    "@cleanup@\n" = "    tvp_cleanup\n";
  };

  temporaryTemplate = renderTemplate {
    "@temporaryLocal@" = " temporary";
    "@prepareTemporary@\n" = ''
      ${"    "}if temporary=$(mktemp -d "''${TMPDIR:-/tmp}/tvp-step.XXXXXXXXXX"); then
              :
          else
              status=$?
              TVP_FINISHING=1
              tvp_log failure "$name" "$status" || :
              tvp_reraise_cancel
              exit "$status"
          fi

    '';
    "@temporaryDirectory@" = "$temporary";
    "@cleanup@\n" = ''
      tvp_cleanup
      if ! rm -rf -- "$temporary"; then
          printf 'TVP step %s: temporary cleanup failed: %s\n' "$name" "$temporary" >&2 || :
          if (( status == 0 )); then status=74; fi
      fi
    '';
  };
in
{
  lib,
  base,
  bash,
  coreutils,
}:
{
  plan,
  prepareStep ? null,
  temporaryDirectories ? false,
  owned ? false,
  outputs ? [ "out" ],
}:
let
  # The only selection point: never render/serialize the editable full plan.
  activeSteps = (import ./build-steps.nix).active plan;
  selected = if prepareStep == null then activeSteps else map prepareStep activeSteps;
  quote = lib.escapeShellArg;
  outputNames = import ./named-outputs.nix { inherit lib; } outputs;
  multiOutput = outputNames != [ "out" ];
  reserved = import ./reserved-environment.nix { inherit lib; };
  writeScript =
    name: text:
    builtins.derivation {
      inherit name text;
      inherit (base.platform) system;
      builder = "${bash}/bin/bash";
      args = [
        "-euc"
        # Keep Bash holding the log descriptors until cp has terminated. GNU
        # coreutils closes them before exiting; a tail-exec races Nix's EOF kill.
        # -e retains copy failures, while the builtin prevents that tail-exec.
        ''
          ${coreutils}/bin/cp "$textPath" "$out"
          exit 0
        ''
      ];
      passAsFile = [ "text" ];
      preferLocalBuild = false;
      allowSubstitutes = true;
    };
  render =
    step:
    let
      keys = builtins.attrNames step.env;
      bad = builtins.filter (key: reserved key || builtins.elem key outputNames) keys;
      # Explicit known-field projection: additional metadata stays lazy.
      scriptText =
        if owned then
          ''
            set -euo pipefail
            shopt -s inherit_errexit
            set +m
            readonly TVP_SOURCE_ROOT="$1"
            cd -- "$TVP_SOURCE_ROOT"
            ${
              lib.optionalString multiOutput ("readonly " + lib.concatStringsSep " " outputNames + "\n")
            }export PATH=${quote (lib.concatMapStringsSep ":" (p: "${lib.getBin p}/bin") step.tools)}
            ${lib.concatMapStringsSep "\n" (key: "export ${key}=${quote step.env.${key}}") keys}
            TVP_CWD=${quote step.cwd}
            if [[ "$TVP_CWD" != /* ]]; then TVP_CWD="$TVP_SOURCE_ROOT/$TVP_CWD"; fi
            if [[ ! -d "$TVP_CWD" ]]; then
              printf 'TVP step %s: missing cwd: %s\n' ${quote step.name} "$TVP_CWD" >&2
              exit 72
            fi
            cd -- "$TVP_CWD"
            ${step.run}
          ''
        else
          ''
            set -euo pipefail
            shopt -s inherit_errexit
            set +m
            readonly TVP_SOURCE_ROOT="$1"
            cd -- "$TVP_SOURCE_ROOT"
            nativeBuildInputs=(${lib.concatMapStringsSep " " (p: quote (toString p)) step.tools})
            buildInputs=(${lib.concatMapStringsSep " " (p: quote (toString p)) step.libraries})
            # Input/environment setup hooks intentionally remain underneath the fixture.
            # Neither genericBuild nor phase hooks choose/order the step body.
            noDumpEnvVars=1
            source ${quote "${base.stdenv}/setup"}
            trap - EXIT
            set -euo pipefail
            shopt -s inherit_errexit
            ${lib.concatMapStringsSep "\n" (key: "export ${key}=${quote step.env.${key}}") keys}
            TVP_CWD=${quote step.cwd}
            if [[ "$TVP_CWD" != /* ]]; then TVP_CWD="$TVP_SOURCE_ROOT/$TVP_CWD"; fi
            if [[ ! -d "$TVP_CWD" ]]; then
              printf 'TVP step %s: missing cwd: %s\n' ${quote step.name} "$TVP_CWD" >&2
              exit 72
            fi
            cd -- "$TVP_CWD"
            ${step.run}
          '';
    in
    if bad != [ ] then
      throw "TVP step ${step.name}: reserved or malformed env key: ${lib.concatStringsSep ", " bad}"
    else if
      step ? outputSelection
      && !(
        builtins.isString step.outputSelection
        && !(builtins.hasContext step.outputSelection)
        && builtins.elem step.outputSelection outputNames
      )
    then
      throw "TVP step ${step.name}: output selector must name a declared output (${lib.concatStringsSep ", " outputNames})"
    else if
      step ? artifactOutputSelection
      &&
        builtins.sort builtins.lessThan step.artifactOutputSelection
        != builtins.sort builtins.lessThan outputNames
    then
      throw "TVP step ${step.name}: artifact outputs must match the complete declared output list"
    else
      {
        inherit (step) name;
        inherit scriptText;
        script = writeScript "tvp-step-${step.name}.sh" scriptText;
      };
  active = map render selected;
  outputBindings =
    if multiOutput then
      assert owned || throw "TVP named outputs: requires the owned runner";
      lib.concatMapStringsSep " " (name: ''${name}="''${${name}:?missing output ${name}}"'') outputNames
    else
      ''out="''${out:-$TVP_SOURCE_ROOT/result}"'';
  stageTemplate =
    assert lib.hasInfix "@outputBindings@" template;
    builtins.replaceStrings [ "@outputBindings@" ] [ outputBindings ] (
      if temporaryDirectories then temporaryTemplate else sharedTemplate
    );
  renderRunner = stepCommand: ''
    #!${bash}/bin/bash
    set -euo pipefail
    shopt -s inherit_errexit
    export PATH=${quote "${coreutils}/bin"}
    readonly TVP_BASH=${quote "${bash}/bin/bash"}
    readonly TVP_ENV=${quote "${coreutils}/bin/env"}
    ${stageTemplate}
    ${lib.concatStringsSep "\n" (
      builtins.genList (index: stepCommand index (builtins.elemAt active index)) (builtins.length active)
    )}
    # Close cancellation gaps after the last step and during normal exit.
    TVP_FINISHING=1
    tvp_reraise_cancel
  '';
  text = renderRunner (_: s: "tvp_step ${quote s.name} ${quote s.script}");
  inlineText = renderRunner (
    index: s: ''tvp_step ${quote s.name} "$TVP_STEP_DIR/${toString index}"''
  );
  childScripts = map (s: s.scriptText) active;
in
{
  inherit text childScripts;
  scriptAttributes = {
    TVP_STAGE_RUNNER = inlineText;
    TVP_STAGE_SCRIPTS = childScripts;
  };
  command = ''
    TVP_STEP_DIR="$PWD/tvp-stage-scripts"
    ${coreutils}/bin/mkdir -m 0700 "$TVP_STEP_DIR"
    for TVP_STEP_INDEX in "''${!TVP_STAGE_SCRIPTS[@]}"; do
      printf '%s' "''${TVP_STAGE_SCRIPTS[$TVP_STEP_INDEX]}" > "$TVP_STEP_DIR/$TVP_STEP_INDEX"
    done
    printf '%s' "$TVP_STAGE_RUNNER" > "$TVP_STEP_DIR/runner.sh"
    TVP_STEP_DIR="$TVP_STEP_DIR" ${bash}/bin/bash "$TVP_STEP_DIR/runner.sh" "$PWD/workspace"
  '';
  # Active-only dependency projection, useful for inspection without realizing it.
  inputs = lib.concatMap (s: s.tools ++ s.libraries) selected;
  # Fixtures use this standalone form to exercise the runner directly.
  script = writeScript "tvp-build-step-runner" text;
}
