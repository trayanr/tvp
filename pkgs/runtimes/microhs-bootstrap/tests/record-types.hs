module RecordTypes (Attributes(value, count, untouched), attributes) where

-- Export the ordinary record's selectors without exposing its constructor.
data Attributes = Attributes
  { value :: String, count :: Int, untouched :: Bool }

attributes :: String -> Int -> Bool -> Attributes
attributes = Attributes
