module OrphanInstance where

import OrphanBridge ()
import OrphanType

instance Eq Token where
  Token left == Token right = left == right
