module Main where

import Text.PrettyPrint (nest, render, text, vcat)
import System.IO (hPutStrLn, stderr)

-- Exercise the exact render/nest/vcat/text interface and recursive shape used
-- by Happy 1.21.0 data/GLR_Lib.hs's HAPPY_DEBUG Show (TStack a) implementation.
data TStack a = TS { top :: Int, ts_tail :: [(a, TStack a)] }

instance Show a => Show (TStack a) where
  show ts = "St" ++ show (top ts) ++ "\n" ++ render (spp (ts_tail ts))
    where
      spp ss = nest 2
        (vcat [vcat [text (show (value, top child)), spp (ts_tail child)]
              | (value, child) <- ss])

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("pretty GLR debug: " ++ name)
  if ok then return () else error name

main :: IO ()
main = do
  let leaf = TS 3 [] :: TStack String
      root = TS 7 [("leaf", leaf)]
  check "Happy's recursive debug-stack pretty-printing interface is installed"
    (show root == "St7\n  (\"leaf\",3)" && show leaf == "St3\n")
  hPutStrLn stderr (show root)
  check "debug rendering retains sibling order and nested indentation"
    (show (TS 9 [("left", TS 1 []), ("right", TS 2 [])])
      == "St9\n  (\"left\",1)\n  (\"right\",2)")
  putStrLn "pretty-glr-debug-ok"
