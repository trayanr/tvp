module Main where
import Constants

main = if intBits == 32 && sizeTBytes == 8
  then putStrLn "ghc-installed-hsc2hs-ok"
  else error "installed hsc2hs disagrees with the declared x86_64 C ABI"
