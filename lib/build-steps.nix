# Public, pure operations for inspecting and editing ordered build steps.
# Plans are ordered record lists. Names are context-free, dot-separated components
# ([a-zA-Z][a-zA-Z0-9_-]*), with at least a namespace and a local name.
# Edits: insertBefore/insertAfter target records plan; replace target (old: ...)
# plan; append records plan; delete target plan. All validate the complete input
# and result, including disabled records. replace preserves only what its callback
# returns: use old: old // { run = ...; } to retain enabled and other fields.
let
  fail = message: throw "TVP build steps: ${message}";
  component = name: builtins.isString name && builtins.match "[a-zA-Z][a-zA-Z0-9_-]*" name != null;
  validName =
    name:
    builtins.isString name
    && !builtins.hasContext name
    && builtins.match "[a-zA-Z][a-zA-Z0-9_-]*(\\.[a-zA-Z][a-zA-Z0-9_-]*)+" name != null;
  checkName =
    name:
    if validName name then name else fail "expected a namespaced name (for example json-c.configure)";
  validate =
    plan:
    if !builtins.isList plan then
      fail "expected an ordered list of records"
    else
      builtins.seq (builtins.foldl' (
        seen: step:
        if !builtins.isAttrs step then
          fail "expected a step record"
        else if !(step ? name) then
          fail "step is missing name"
        else
          let
            name = checkName step.name;
          in
          if
            (step.kind or "command") == "split"
            &&
              builtins.attrNames step != [
                "kind"
                "name"
              ]
          then
            fail "${name}: split accepts only kind and name"
          else if !builtins.isBool (step.enabled or true) then
            fail "${name}: enabled must be a Boolean"
          else if builtins.hasAttr name seen then
            fail "duplicate name '${name}'"
          else
            seen // { ${name} = true; }
      ) { } plan) plan;
  edit =
    target: transform: plan:
    let
      checked = validate plan;
      name = checkName target;
    in
    builtins.seq checked (
      if !builtins.any (step: step.name == name) checked then
        fail "missing target '${name}'"
      else
        validate (builtins.concatMap (step: if step.name == name then transform step else [ step ]) checked)
    );
  get =
    target: plan:
    let
      name = checkName target;
      matching = builtins.filter (step: step.name == name) (validate plan);
    in
    if matching == [ ] then fail "missing target '${name}'" else builtins.head matching;
  modify = target: update: edit target (old: [ (old // update old) ]);

  # Defaults are data only. "." denotes the future prepared source root; this
  # module implements neither cwd changes nor shell/environment isolation.
  defaults = {
    enabled = true;
    cwd = ".";
    tools = [ ];
    libraries = [ ];
    env = { };
  };
  activeShape =
    record:
    let
      step = defaults // record;
    in
    if !builtins.isString step.cwd then
      fail "${step.name}: cwd must be a string"
    else if !builtins.isList step.tools || !builtins.isList step.libraries then
      fail "${step.name}: tools and libraries must be lists"
    else if !builtins.isAttrs step.env then
      fail "${step.name}: env must be an attribute set"
    else if !builtins.all builtins.isString (builtins.attrValues step.env) then
      fail "${step.name}: env values must be strings"
    else if !(step ? run) || !builtins.isString step.run then
      fail "${step.name}: run must be a string"
    else
      step;
in
{
  inherit validate get modify;
  names = plan: map (step: step.name) (validate plan);
  disable =
    target:
    modify target (_: {
      enabled = false;
    });
  enable =
    target:
    modify target (_: {
      enabled = true;
    });
  apply =
    edits: plan: builtins.foldl' (current: change: validate (change current)) (validate plan) edits;

  # Inspect commands only on request. Disabled commands can refer to inputs
  # that intentionally do not exist on the selected platform.
  inspect =
    target: plan:
    let
      describe =
        step:
        let
          kind = step.kind or "command";
          enabled = step.enabled or true;
          summary = {
            inherit (step) name;
            inherit kind enabled;
          };
        in
        if target == null || !enabled || kind == "split" then
          summary
        else
          let
            command = activeShape step;
          in
          summary
          // {
            inherit (command) run cwd env;
            tools = map toString command.tools;
            libraries = map toString command.libraries;
          };
    in
    if target == null then map describe (validate plan) else [ (describe (get target plan)) ];

  split = name: {
    kind = "split";
    name = checkName name;
  };
  partition =
    plan:
    let
      checked = validate plan;
      length = builtins.length checked;
      markers = builtins.filter (i: ((builtins.elemAt checked i).kind or "command") == "split") (
        builtins.genList (i: i) length
      );
      count = builtins.length markers;
      split = count == 1;
      boundary = if split then builtins.head markers else length;
      first = builtins.genList (builtins.elemAt checked) boundary;
      second =
        if split then
          builtins.genList (i: builtins.elemAt checked (boundary + 1 + i)) (length - boundary - 1)
        else
          [ ];
      enabled = xs: builtins.any (s: s.enabled or true) xs;
    in
    if count > 1 then
      fail "at most one split is supported"
    else if !enabled first || (split && !enabled second) then
      fail "empty active partition"
    else
      {
        inherit first second split;
      };
  # Select a named prefix without evaluating step payloads.
  through =
    name: plan:
    let
      target = checkName name;
      checked = validate plan;
      indices = builtins.genList (i: i) (builtins.length checked);
      matches = builtins.filter (i: (builtins.elemAt checked i).name == target) indices;
    in
    if matches == [ ] then
      fail "missing target '${target}'"
    else
      builtins.genList (builtins.elemAt checked) (builtins.head matches + 1);

  # sequence [ record [ record record ] ... ] returns the usual validated plan.
  # Flatten once, preserving records and lazy payloads including string contexts;
  # deeper groups/nonrecords fail through validate. Edits and runner stay unchanged.
  sequence =
    groups:
    if !builtins.isList groups then
      fail "sequence expects a list of records or flat record groups"
    else
      validate (builtins.concatMap (item: if builtins.isList item then item else [ item ]) groups);
  namespace =
    prefix: records:
    if !component prefix || builtins.hasContext prefix then
      fail "namespace must be a context-free name component"
    else if !builtins.isList records then
      fail "namespace expects a list of locally named records"
    else
      validate (
        map (
          step:
          if !builtins.isAttrs step || !(step ? name) then
            fail "namespace expects locally named records"
          else if !component step.name || builtins.hasContext step.name then
            fail "local name must be a context-free name component"
          else
            step // { name = "${prefix}.${step.name}"; }
        ) records
      );
  insertBefore = target: records: edit target (old: records ++ [ old ]);
  insertAfter = target: records: edit target (old: [ old ] ++ records);
  replace = target: update: edit target (old: [ (update old) ]);
  append = records: plan: builtins.seq (validate plan) (validate (plan ++ records));
  delete = target: edit target (_: [ ]);

  # Call once after edits, before collecting inputs or constructing derivations.
  # Validate names/enabled eagerly; check active field shapes but never deep-force
  # records, tool/library elements or additional metadata. Disabled payloads are
  # never inspected. Strings retain their original Nix dependency contexts.
  active =
    plan:
    let
      selected = map activeShape (
        builtins.filter (
          step:
          if (step.kind or "command") == "split" then
            fail "partition split before selecting commands"
          else
            step.enabled or true
        ) (validate plan)
      );
    in
    builtins.seq (builtins.foldl' (ok: step: builtins.seq step ok) true selected) selected;
}
