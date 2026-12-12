module RecordChecks (recordChecks) where

import Control.Exception (SomeException, evaluate, try)
import Data.Records (SetField(..))
import RecordTypes (Attributes(value, count, untouched), attributes)
import System.IO (hPutStrLn, stderr)

-- Keep this unannotated lambda/local-let shape: Happy emits it for attributes.
reset = \r -> let q = r { count = 0, value = [] } in q

increment = \r -> let q = r { count = count r + 1, value = 'a' : value r } in q

data Partial = Present { partialCount :: Int } | Absent Bool
clearPartial = \r -> let q = r { partialCount = 0 } in q

data Box a = Box { payload :: a, stable :: Int }
change :: Box Int -> Box String
change r = r { payload = "changed" }

data Outer = Outer { inner :: Attributes }
nested :: Outer -> Outer
nested r = r { inner.count = 8 }

-- A real, explicitly typed overloaded update must retain its own dictionary,
-- despite the visible ordinary Attributes.count selector.
data Opaque = Opaque Int
instance SetField "count" Opaque Int where
  setField _ _ n = Opaque n

custom :: Opaque -> Opaque
custom r = r { count = 7 }

generic :: forall r . SetField "count" r Int => r -> r
generic r = r { count = 11 }

opaqueValue :: Opaque -> Int
opaqueValue (Opaque n) = n

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("microhs records: " ++ name)
  if ok then return () else error name

recordChecks :: IO ()
recordChecks = do
  let input = attributes "before" 41 True
      cleared = reset input
      advanced = increment input
  check "infer numeric/list fields through hidden-constructor selectors"
    (count cleared == 0 && value cleared == "" && untouched cleared
      && count advanced == 42 && value advanced == "abefore")
  check "unmodified fields remain lazy"
    (count (reset (attributes "before" 41 (error "forced untouched field"))) == 0)
  check "partial record update retains its constructor and value"
    (partialCount (clearPartial (Present 42)) == 0)
  missing <- try (evaluate (clearPartial (Absent True)))
    :: IO (Either SomeException Partial)
  check "missing partial field still throws"
    (case missing of Left _ -> True; Right _ -> False)
  let changed = change (Box 3 19)
  check "polymorphic type-changing update is retained"
    (payload changed == "changed" && stable changed == 19)
  check "nested update and record-dot selection are retained"
    ((nested (Outer input)).inner.count == 8)
  check "typed custom and rigid polymorphic updates retain their dictionaries"
    (opaqueValue (custom (Opaque 0)) == 7
      && opaqueValue (generic (Opaque 0)) == 11
      && count (generic input) == 11)
