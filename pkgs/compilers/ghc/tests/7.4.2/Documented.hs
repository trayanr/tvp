-- | Native installed documentation fixture.
module Documented (answer, DocumentedValue(..), DocumentedClass(..), isJust) where

import Data.Maybe (isJust)

-- | A documented answer, evaluated by the installed compiler.
answer :: Int
answer = 42

-- | A documented data type with a visible class instance.
data DocumentedValue = DocumentedValue Int

-- | A documented class whose instances require the typechecker metadata API.
class DocumentedClass a where
  documentedAnswer :: a -> Int

instance DocumentedClass DocumentedValue where
  documentedAnswer (DocumentedValue value) = value
