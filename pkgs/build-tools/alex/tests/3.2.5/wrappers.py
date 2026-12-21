"""Write small installed consumers for every Alex3.2.5 wrapper interface."""
from pathlib import Path
import sys

checks = []


def grammar(module, wrapper, rules, footer, encoding=None):
    Path(module + '.x').write_text(
        '{\nmodule ' + module + ' where\nimport qualified Data.ByteString.Lazy.Char8 as L\nimport qualified Data.ByteString.Char8 as S\n}\n%wrapper "' + wrapper
        + '"\n' + ('%encoding "' + encoding + '"\n' if encoding else '') + 'tokens :-\n' + rules + '\n{\n' + footer + '\n}\n')
    checks.append(module)


for module, wrapper in [('Basic', 'basic'), ('BasicBytes', 'basic-bytestring'),
                        ('StrictBytes', 'strict-bytestring')]:
    byte = wrapper != 'basic'
    unpack = ('S.unpack' if wrapper == 'strict-bytestring' else 'L.unpack') if byte else 'id'
    input_ = ('S.pack' if wrapper == 'strict-bytestring' else 'L.pack') if byte else 'id'
    grammar(module, wrapper, r'''
  $white+ ;
  "if" / "!" { const "guarded-if" }
  [a-z]+ { WORD }
  "==" { const "equal-two" }
  "=" { const "equal-one" }
  "!" { const "bang" }
'''.replace('WORD', unpack), '''check :: Bool
check = alexScanTokens (INPUT "if! letter == =")
  == ["guarded-if", "bang", "letter", "equal-two", "equal-one"]
'''.replace('INPUT', input_))

for module, wrapper in [('Posn', 'posn'), ('PosnBytes', 'posn-bytestring')]:
    byte = wrapper.endswith('bytestring')
    unpack = 'L.unpack text' if byte else 'text'
    input_ = ('S.pack' if wrapper == 'strict-bytestring' else 'L.pack') if byte else 'id'
    grammar(module, wrapper, r'''
  $white+ ;
  [a-z]+ { located }
''', '''located (AlexPn offset line column) text = (TEXT, (offset, line, column))
check :: Bool
check = alexScanTokens (INPUT "a\\tbb\\nc")
  == [("a", (0, 1, 1)), ("bb", (2, 1, 9)), ("c", (5, 2, 1))]
'''.replace('TEXT', unpack).replace('INPUT', input_))

for module, wrapper in [('MonadLexer', 'monad'), ('MonadBytes', 'monad-bytestring'),
                        ('UserState', 'monadUserState'),
                        ('UserStateBytes', 'monadUserState-bytestring')]:
    byte = wrapper.endswith('bytestring')
    user = wrapper.startswith('monadUserState')
    input_ = ('S.pack' if wrapper == 'strict-bytestring' else 'L.pack') if byte else 'id'
    text = 'L.unpack (L.take (fromIntegral len) input)' if byte else 'take len input'
    action = ('Alex $ \\s -> Right (s { alex_ust = alex_ust s + 1 }, TEXT)' if user
              else 'return (TEXT)').replace('TEXT', text)
    footer = '''alexEOF :: Alex String
alexEOF = return ""
word INPUT_PATTERN len = ACTION
loop = do
  next <- alexMonadScan
  if null next then return [] else do rest <- loop; return (next : rest)
'''.replace('ACTION', action).replace('INPUT_PATTERN', '(_, _, input, _)' if byte else '(_, _, _, input)')
    if user:
        footer += '''type AlexUserState = Int
alexInitUserState = 40
check :: Bool
check = runAlex (INPUT "alpha /* hidden */ beta") (do
  words <- loop
  count <- Alex $ \\s -> Right (s, alex_ust s)
  return (words, count)) == Right (["alpha", "beta"], 42)
'''.replace('INPUT', input_)
    else:
        footer += '''check :: Bool
check = runAlex (INPUT "alpha /* hidden */ beta") loop == Right ["alpha", "beta"]
  && (case runAlex (INPUT "alpha @") loop of Left _ -> True; Right _ -> False)
  && runAlex (INPUT "") (alexSetStartCode 7 >> alexGetStartCode) == Right 7
'''.replace('INPUT', input_)
    grammar(module, wrapper, r'''
  <0> $white+ { skip }
  <0> "/*" { begin comment }
  <comment> "*/" { begin 0 }
  <comment> [^\*]+ { skip }
  <comment> \* { skip }
  <0> [a-z]+ { word }
''', footer)

grammar('UnicodeText', 'basic', '\n  "αβ" { const "pair" }\n  "𐀀" { const "non-bmp" }\n',
    'check = alexScanTokens "αβ𐀀" == ["pair", "non-bmp"]')
grammar('UnicodeBytes', 'basic-bytestring', '\n  "αβ" { const "pair" }\n  "𐀀" { const "non-bmp" }\n',
    'check = alexScanTokens (L.pack "\\206\\177\\206\\178\\240\\144\\128\\128") == ["pair", "non-bmp"]')
# Alex3.2.5's --latin1 documentation explicitly excludes String/basic:
# that wrapper still UTF-8-encodes input. Feed the actual Latin-1 byte through
# the byte-oriented wrapper, retaining the non-ASCII encoding assertion.
grammar('Latin1', 'basic-bytestring', '\n  "é" { const "latin1" }\n',
    'check = alexScanTokens (L.pack "\\233") == ["latin1"]')

# Source directives select encoding without a command-line override.
grammar('SourceLatin1', 'basic-bytestring', '\n  "é" { const "latin1-source" }\n',
    'check = alexScanTokens (L.pack "\\233") == ["latin1-source"]', encoding='iso-8859-1')
grammar('SourceUTF8', 'basic-bytestring', '\n  "αβ" { const "utf8-source" }\n',
    'check = alexScanTokens (L.pack "\\206\\177\\206\\178") == ["utf8-source"]', encoding='utf-8')

gscan = Path(sys.argv[1]).read_text().replace('gscanCheck', 'check')
Path('Gscan.x').write_text(gscan)
checks.append('Gscan')
Path('Main.hs').write_text('module Main where\n'
    + 'import Control.Exception (SomeException, evaluate, try)\n'
    + 'import Data.List (isInfixOf)\n'
    + 'import System.IO (hPutStrLn, stderr)\n'
    + 'import qualified Data.ByteString.Lazy.Char8 as ByteString\n'
    + '\n'.join('import qualified ' + module for module in checks)
    + '''
positionError :: Int -> IO Bool
positionError size = do
  result <- try (evaluate size) :: IO (Either SomeException Int)
  return (case result of
    Left exception -> "lexical error at line 1, column 1" `isInfixOf` show exception
    Right _ -> False)

checkWrapper :: String -> Bool -> IO ()
checkWrapper name ok = do
  hPutStrLn stderr ("alex wrapper: " ++ name)
  if ok then return () else error ("wrapper assertion failed: " ++ name)

main :: IO ()
main = do
  textError <- positionError (length (Posn.alexScanTokens "@"))
  bytesError <- positionError (length (PosnBytes.alexScanTokens (ByteString.pack "@")))
  checkWrapper "positional error diagnostics" (textError && bytesError)
'''
    + ''.join('  checkWrapper "' + module + '" ' + module + '.check\n' for module in checks)
    + '  putStrLn "alex-wrappers-ok"\n')
Path('modules.txt').write_text('\n'.join(checks) + '\n')
