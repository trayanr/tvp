module Main where
import Data.List (sort)
import qualified Data.Text as Text
main =
  if sort [3,1,2] == [1,2,3]
    && (product [1..25] :: Integer) == 15511210043330985984000000
    && Text.unpack (Text.pack "Haskell λ") == "Haskell λ"
  then putStrLn "language-ok"
  else error "installed source compiler language/library integration failed"
