module Main where
import qualified Basic
main :: IO ()
main = if Basic.basicCheck then putStrLn "alex-generator-ok"
  else error "debug scanner changed token behavior"
