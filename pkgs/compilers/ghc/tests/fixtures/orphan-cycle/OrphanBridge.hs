module OrphanBridge (bridge) where

import {-# SOURCE #-} OrphanInstance ()
import OrphanType

bridge :: Token -> Bool
bridge token = token == Token 42
