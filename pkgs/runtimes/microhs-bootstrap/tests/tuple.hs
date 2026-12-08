module TupleChecks (tupleChecks) where

-- Use only the ordinary implicit Prelude: an explicit instance-module or
-- Data.Bifunctor import would hide the visibility defect exposed by mtl.
tupleChecks :: Bool
tupleChecks =
  fmap (+ 1) ("f", 41 :: Int) == ("f", 42)
    && (pure 42 :: (String, Int)) == ("", 42)
    && (("a", (+ 1)) <*> ("b", 41 :: Int)) == ("ab", 42)
    && (("a", 41 :: Int) >>= \n -> ("b", n + 1)) == ("ab", 42)
    && foldMap (\n -> [n]) ("log", 42 :: Int) == [42]
    && traverse (\n -> Just (n + 1)) ("log", 41 :: Int) == Just ("log", 42)
