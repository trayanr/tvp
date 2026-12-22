{ lib }:
{
  # Older launchers already have the selected shebang. Preserve it and set PATH.
  bashAndPerl =
    {
      bash,
      perl,
      runtimePath,
      indent ? "",
    }:
    lib.replaceStrings [ "\n" ] [ "\n${indent}" ] (
      lib.removeSuffix "\n" ''
        for script in "$out/bin/"*; do
          test -f "$script" && test ! -L "$script" || continue
          first=$(head -c 128 "$script" | tr -d '\000' | head -n1)
          case "$first" in
            '#!${bash}/bin/bash'*) language=bash ;;
            '#!${perl}/bin/perl'*) language=perl ;;
            *) continue ;;
          esac
          {
            head -n1 "$script"
            case "$language" in
              bash) printf 'export PATH="%s:%s"\n' "$out/bin" '${runtimePath}' ;;
              perl) printf '$ENV{PATH} = "%s:%s";\n' "$out/bin" '${runtimePath}' ;;
            esac
            tail -n+2 "$script"
          } > "$script.bound"
          chmod --reference="$script" "$script.bound"
          mv "$script.bound" "$script"
        done
      ''
    );

  # Newer bindists also ship /bin/sh scripts. Select Bash and set PATH.
  bashOnly =
    { bash, runtimePath }:
    lib.removeSuffix "\n" ''
      for script in "$out/bin/"*; do
        test -f "$script" && test ! -L "$script" || continue
        case "$(head -c 128 "$script" | tr -d '\000' | head -n1)" in
          '#!${bash}/bin/bash'*|'#!/bin/sh'*) ;;
          *) continue ;;
        esac
        {
          printf '%s\n' '#!${bash}/bin/bash' 'export PATH="${runtimePath}"'
          tail -n+2 "$script"
        } > "$script.bound"
        chmod --reference="$script" "$script.bound"
        mv "$script.bound" "$script"
      done
    '';
}
