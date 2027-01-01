# Bind the helper to each selected interpreter and rebind it after every edit.
{ tvp }:
let
  bundleFor = ruby: options: tvp.lib.ruby.bundlerEnv (options // { inherit tvp ruby; });
  bind =
    ruby:
    let
      decorate =
        value:
        let
          selected =
            value
            // outputs
            // {
              inherit all;
              __tvpRebind = select: bind (select value);
              bundlerEnv = bundleFor selected;
              override = change: bind (value.override change);
              edit = change: bind (value.edit change);
              editSteps = change: bind (value.editSteps change);
              editRuntime = change: bind (value.editRuntime change);
            };
        in
        selected;
      all = map decorate ruby.all;
      outputs = builtins.listToAttrs (
        map (name: {
          inherit name;
          value = decorate ruby.${name};
        }) ruby.outputs
      );
    in
    decorate ruby;
in
bind
