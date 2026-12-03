{ tvp }:
{
  package,
  lib,
  context,
}:
let
  runtime = import ../../with-extensions.nix {
    inherit lib tvp;
    php = package.php;
    extensions = [ package ];
  };
in
context.mkSuite {
  inherit package;
  tools = [ runtime ];
  tests = {
    load = {
      script = ''${runtime}/bin/php -r 'echo phpversion("mbstring");' '';
      expected = package.version;
    };
    roundtrip = {
      script = ''
        ${runtime}/bin/php -r '
          if (mb_strlen("é猫", "UTF-8") !== 2 || mb_strtoupper("élan", "UTF-8") !== "ÉLAN") {
            throw new RuntimeException("Multibyte text handling failed");
          }
          ${lib.optionalString (lib.versionAtLeast package.php.version "8.6") ''
            // PHP 8.6 deprecates the Oniguruma interface but retains its behavior.
            $deprecations = [];
            set_error_handler(static function (int $severity, string $message) use (&$deprecations): bool {
              if ($severity !== E_DEPRECATED) {
                throw new ErrorException($message, 0, $severity);
              }
              $deprecations[] = $message;
              return true;
            });
          ''}if (!mb_regex_encoding("UTF-8") || !mb_ereg("^é.$", "é猫")) {
            throw new RuntimeException("Multibyte regex handling failed");
          }
          ${lib.optionalString (lib.versionAtLeast package.php.version "8.6") ''
            restore_error_handler();
            if ($deprecations !== [
              "Function mb_regex_encoding() is deprecated since 8.6, because the underlying library is no longer maintained",
              "Function mb_ereg() is deprecated since 8.6, because the underlying library is no longer maintained",
            ]) {
              throw new RuntimeException("Unexpected multibyte regex deprecations");
            }
          ''}echo "mbstring-text-and-regex";
        '
      '';
      expected = "mbstring-text-and-regex";
    };
  };
}
