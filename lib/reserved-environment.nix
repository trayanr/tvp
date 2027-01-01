# Reserved by the stage runner or the process environment.
{ lib }:
key:
builtins.match "[a-zA-Z_][a-zA-Z0-9_]*" key == null
||
  builtins.match "(BASH.*|SHELLOPTS|SHELL|ENV|IFS|PATH|CDPATH|GLOBIGNORE|POSIXLY_CORRECT|TVP_.*|LD_.*)" key
  != null
|| (
  lib.hasPrefix "NIX_" key
  && !(builtins.elem key [
    "NIX_CFLAGS_COMPILE"
    "NIX_CFLAGS_LINK"
    "NIX_LDFLAGS"
  ])
)
|| builtins.elem key [
  "out"
  "outputs"
  "HOME"
  "TMPDIR"
  "PWD"
  "OLDPWD"
  "SHLVL"
  "buildInputs"
  "nativeBuildInputs"
  "initialPath"
  "noDumpEnvVars"
  "preHook"
  "postHook"
]
