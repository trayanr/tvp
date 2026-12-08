module ApplicativeChecks (applicativeChecks) where

import Control.Applicative (liftA, liftA2, liftA3)

-- This valid definition is used by containers' internal State functor.
-- Its Applicative implementation supplies the independent mapping primitive.
data ViaApplicative a = ViaApplicative [String] a

instance Functor ViaApplicative where
  fmap = liftA

instance Applicative ViaApplicative where
  pure = ViaApplicative []
  ViaApplicative before f <*> ViaApplicative after a =
    ViaApplicative (before ++ after) (f a)

input :: String -> Int -> ViaApplicative Int
input label value = ViaApplicative [label] value

unpack :: ViaApplicative a -> ([String], a)
unpack (ViaApplicative effects value) = (effects, value)

applicativeChecks :: Bool
applicativeChecks =
  unpack (fmap (+ 1) (input "fmap" 41)) == (["fmap"], 42)
    && unpack (liftA (* 2) (input "liftA" 21)) == (["liftA"], 42)
    && unpack (liftA2 (-) (input "left" 50) (input "right" 8))
      == (["left", "right"], 42)
    && unpack (liftA3 (\a b c -> a - b + c)
      (input "first" 50) (input "second" 10) (input "third" 2))
      == (["first", "second", "third"], 42)
