# Pure native environment composition. No filesystem discovery or setup hooks.
{ lib, base }:
let
  fail = message: throw "TVP environment: ${message}";
  unique = lib.unique;
  interface = p: p.development or { };
  expand =
    libraries:
    lib.unique (lib.concatMap (p: [ p ] ++ expand ((interface p).libraries or [ ])) libraries);
  directories =
    p:
    let
      d = interface p;
    in
    {
      includes =
        d.includes
          or (map (directory: "${lib.getDev p}/${directory}") (d.includeDirectories or [ "include" ]));
      libraries = d.libraryDirectories or [ "${lib.getLib p}/lib" ];
      pkgconfig =
        d.pkgconfig or [
          "${lib.getDev p}/lib/pkgconfig"
          "${lib.getDev p}/share/pkgconfig"
        ];
    };
  protected = import ./reserved-environment.nix { inherit lib; };
  encode =
    key: args:
    if
      !(builtins.elem key [
        "NIX_CFLAGS_COMPILE"
        "NIX_CFLAGS_LINK"
        "NIX_LDFLAGS"
      ])
    then
      fail "${key}: no owned flag encoder; use the tool's explicit scalar protocol"
    else if
      !builtins.isList args
      || !builtins.all (
        a:
        builtins.isString a
        && a != ""
        && builtins.match ".*[[:space:]].*" a == null
        && (key != "NIX_LDFLAGS" || !lib.hasInfix "," a)
      ) args
    then
      fail "${key}: unsupported argument encoding (expected nonempty whitespace-free arguments)"
    else
      lib.concatStringsSep " " args;
in
{
  tools ? [ ],
  libraries ? [ ],
  overrides ? { },
}:
let
  resolved = expand libraries;
  direct = base ? compiler;
  cc = if direct then base.compiler else base.stdenv.cc;
  baselineTools = if direct then [ base.shell ] ++ base.baselineTools else base.stdenv.initialPath;
  baseline = {
    values = {
      CC = "${cc}/bin/cc";
      CXX = "${cc}/bin/c++";
      AR = "${cc.bintools}/bin/ar";
      AS = "${cc.bintools}/bin/as";
      LD = "${cc.bintools}/bin/ld";
      NM = "${cc.bintools}/bin/nm";
      RANLIB = "${cc.bintools}/bin/ranlib";
      STRIP = "${cc.bintools}/bin/strip";
      READELF = "${cc.bintools}/bin/readelf";
      OBJCOPY = "${cc.bintools}/bin/objcopy";
      LC_ALL = "C";
      TZ = "UTC";
    };
    flags = {
      NIX_CFLAGS_COMPILE = lib.concatMap (
        p:
        lib.concatMap (d: [
          "-isystem"
          d
        ]) (directories p).includes
      ) resolved;
      NIX_LDFLAGS = lib.concatMap (
        p:
        lib.concatMap (d: [
          "-L${d}"
          "-rpath"
          d
        ]) (directories p).libraries
      ) resolved;
    };
  };
  contributions = [
    {
      origin = "base ${base.name}";
      data = baseline;
    }
  ]
  ++ map (tool: {
    origin = "tool ${tool.name or (toString tool)}";
    data =
      if tool ? buildEnvironment then
        tool.buildEnvironment {
          inherit tool base;
          libraries = resolved;
          inherit directories;
        }
      else
        { };
  }) ((lib.optional direct base.shell) ++ (if direct then base.baselineTools else [ ]) ++ tools);
  entries =
    origin: data:
    lib.concatMap
      (
        kind:
        map (key: {
          inherit origin kind key;
          value = data.${kind}.${key};
        }) (builtins.attrNames (data.${kind} or { }))
      )
      [
        "values"
        "paths"
        "flags"
      ];
  replacements = entries "recipe overrides" overrides;
  replaced = map (e: e.key) replacements;
  all =
    lib.concatMap (
      c: builtins.filter (e: !(builtins.elem e.key replaced)) (entries c.origin c.data)
    ) contributions
    ++ replacements;
  validPaths =
    paths:
    builtins.isAttrs paths
    && paths ? separator
    && paths ? entries
    && builtins.isString paths.separator
    && paths.separator != ""
    && builtins.isList paths.entries
    && builtins.all (
      p: builtins.isString p && p != "" && !lib.hasInfix paths.separator p
    ) paths.entries;

  validateEntry =
    entry@{
      key,
      kind,
      value,
      origin,
    }:
    if protected key then
      fail "protected variable ${key} from ${origin}"
    else if kind == "values" && !builtins.isString value then
      fail "${key}: scalar from ${origin} must be a string"
    else if kind == "flags" && !(builtins.isList value && builtins.all builtins.isString value) then
      fail "${key}: flags from ${origin} must be strings"
    else if kind == "paths" && !validPaths value then
      fail "${key}: invalid paths from ${origin}"
    else
      entry;

  # Preserve contribution order. Deduplicate paths only when rendering.
  mergeValues =
    old: entry:
    let
      conflict = fail "${entry.key}: conflict between ${old.origin} (${old.kind}) and ${entry.origin} (${entry.kind})";
    in
    if old == null then
      entry
    else if old.kind != entry.kind then
      conflict
    else if entry.kind == "values" then
      if old.value == entry.value then old else conflict
    else if entry.kind == "flags" then
      old // { value = old.value ++ entry.value; }
    else if old.value.separator != entry.value.separator then
      conflict
    else
      old
      // {
        value = old.value // {
          entries = old.value.entries ++ entry.value.entries;
        };
      };

  mergeEntry =
    environment: entry:
    let
      checked = validateEntry entry;
      previous = environment.${checked.key} or null;
    in
    environment // { ${checked.key} = mergeValues previous checked; };

  merged = builtins.foldl' mergeEntry { } all;
  env = lib.mapAttrs (
    key: e:
    if e.kind == "values" then
      e.value
    else if e.kind == "flags" then
      encode key e.value
    else
      lib.concatStringsSep e.value.separator (unique e.value.entries)
  ) merged;
in
{
  tools =
    tools
    ++ [
      cc
      cc.bintools
    ]
    # Reduced libc profiles may explicitly declare no executable tools.
    ++ (cc.libcTools or [ (lib.getBin cc.libc) ])
    ++ baselineTools;
  libraries = resolved;
  inherit env;
  # Structured data remains inspectable until the adapter renders it.
  environmentContributions = merged;
}
