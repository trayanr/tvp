module SignalChecks (signalMode) where

import qualified MicroHs.Runtime.Signal as S
import qualified Control.Exception as E
import Control.Concurrent
import Control.Monad (unless)
import Foreign.C.Error (eNOENT, errnoToIOError)
import System.IO (hPutStrLn, stderr, hFlush, stdout)
import System.IO.Error (IOException, ioeGetLocation, ioe_errno, ioeSetErrorString)
import System.Mem (performGCWithReduction)

check :: String -> Bool -> IO ()
check name ok = do
  hPutStrLn stderr ("microhs signals: " ++ name)
  unless ok (error name)

withHandler :: S.Signal -> S.Handler -> IO a -> IO a
withHandler sig handler action =
  E.bracket (S.installHandler sig handler)
    (\old -> S.installHandler sig old >> return ()) (\_ -> action)

signalChecks :: IO ()
signalChecks = do
  checkSignal "SIGINT" S.sigINT
  checkSignal "SIGQUIT" S.sigQUIT

checkSignal :: String -> S.Signal -> IO ()
checkSignal name sig = do
  mainThread <- myThreadId
  oldEvents <- newEmptyMVar
  newEvents <- newEmptyMVar
  initial <- S.installHandler sig (S.Catch (putMVar oldEvents "old callback λ"))
  E.finally (do
    previous <- S.installHandler sig (S.Catch (do
      tid <- myThreadId
      masking <- E.getMaskingState
      putMVar newEvents (tid /= mainThread && masking == E.Unmasked)))
    performGCWithReduction
    case previous of
      S.Catch action -> action
      _ -> error (name ++ ": replacement lost the previous callback")
    old <- takeMVar oldEvents
    check (name ++ " previous callback survives ownership transfer and GC") (old == "old callback λ")
    S.raiseSignal sig
    scheduled <- takeMVar newEvents
    check (name ++ " callback runs on a separate unmasked runtime thread") scheduled
    replaced <- S.installHandler sig previous
    performGCWithReduction
    case replaced of
      S.Catch action -> action
      _ -> error (name ++ ": replacement did not return the installed callback")
    returned <- takeMVar newEvents
    check (name ++ " second returned callback survives ownership transfer") (not returned)
    S.raiseSignal sig
    restored <- takeMVar oldEvents
    check (name ++ " restored callback remains live after moving GC") (restored == "old callback λ")
    _ <- S.installHandler sig S.Ignore
    S.raiseSignal sig
    absent <- tryTakeMVar oldEvents
    check (name ++ " Ignore suppresses delivery") (absent == Nothing)
    once <- newEmptyMVar
    ignored <- S.installHandler sig (S.CatchOnce (putMVar once "once"))
    case ignored of
      S.Ignore -> return ()
      _ -> error (name ++ ": previous Ignore disposition was not returned")
    performGCWithReduction
    S.raiseSignal sig
    value <- takeMVar once
    oldOnce <- S.installHandler sig S.Ignore
    case oldOnce of
      S.Default -> check (name ++ " CatchOnce restores Default before dispatch") (value == "once")
      _ -> error (name ++ ": CatchOnce retained its callback registration")
    cycles sig 8
    ) (S.installHandler sig initial >> return ())
  where
    cycles _ 0 = return ()
    cycles selected n = do
      event <- newEmptyMVar
      let captured = "rooted callback " ++ show n ++ replicate 37 'λ'
      _ <- S.installHandler selected (S.Catch (putMVar event captured))
      performGCWithReduction
      S.raiseSignal selected
      actual <- takeMVar event
      check (name ++ " installed StablePtr survives GC cycle " ++ show n) (actual == captured)
      cycles selected (n - 1)

ready :: IO ()
ready = putStrLn "signal-ready" >> hFlush stdout

idleCallback :: S.Signal -> IO ()
idleCallback sig = do
  event <- newEmptyMVar
  withHandler sig (S.Catch (putMVar event ())) $ do
    performGCWithReduction
    ready
    -- Deliberately no timer, pipe read or other runnable Haskell thread.
    -- Only the native signal wakeup may resume this blocked MVar waiter.
    takeMVar event
    putStrLn "signal-caught"

throwCallback :: IO ()
throwCallback = do
  mainThread <- myThreadId
  never <- newEmptyMVar
  let original :: IOException
      original = ioeSetErrorString
        (errnoToIOError "signal-callback" eNOENT Nothing (Just "compiler/λ.hs"))
        "preserve the callback exception"
  withHandler S.sigQUIT (S.Catch (throwTo mainThread original)) $ E.mask $ \restore -> do
    performGCWithReduction
    result <- E.try (restore (ready >> takeMVar never)) :: IO (Either IOException ())
    case result of
      Left actual | actual == original
        && ioeGetLocation actual == ioeGetLocation original
        && ioe_errno actual == ioe_errno original -> putStrLn "signal-thrown"
      _ -> error "signal callback changed the exception or failed to target the main thread"

interruptDefault :: Bool -> IO ()
interruptDefault explicit =
  let action = E.mask $ \restore -> do
        result <- E.try (restore (ready >> threadDelay 60000000)) :: IO (Either E.AsyncException ())
        case result of
          Left E.UserInterrupt -> putStrLn "signal-default"
          _ -> error "SIGINT Default did not preserve the runtime UserInterrupt"
  in if explicit then withHandler S.sigINT S.Default action else action

interruptSomeAsync :: IO ()
interruptSomeAsync = E.mask $ \restore -> do
  result <- E.try (restore (ready >> threadDelay 60000000)) :: IO (Either E.SomeAsyncException ())
  case result of
    Left exception -> do
      let generic = E.toException exception
      case (E.fromException generic :: Maybe E.AsyncException) of
        Just E.UserInterrupt -> do
          again <- E.try (E.throwIO exception) :: IO (Either E.AsyncException ())
          case again of
            Left E.UserInterrupt -> putStrLn "signal-some-async"
            _ -> error "rethrow of SomeAsyncException lost UserInterrupt"
        _ -> error "SomeAsyncException catch did not retain the actual UserInterrupt"
    _ -> error "RTS UserInterrupt did not reach the SomeAsyncException catch"

interruptSomeException :: IO ()
interruptSomeException = E.mask $ \restore -> do
  result <- E.try (restore (ready >> threadDelay 60000000)) :: IO (Either E.SomeException ())
  case result of
    Left exception ->
      case (E.fromException exception :: Maybe E.AsyncException,
            E.fromException exception :: Maybe E.SomeAsyncException) of
        (Just E.UserInterrupt, Just _) -> do
          again <- E.try (E.throwIO exception) :: IO (Either E.AsyncException ())
          case again of
            Left E.UserInterrupt -> putStrLn "signal-some-exception"
            _ -> error "rethrow of SomeException lost its asynchronous hierarchy"
        _ -> error "generic catch lost the RTS asynchronous hierarchy"
    _ -> error "RTS UserInterrupt did not reach the SomeException catch"

onceInterrupt :: IO ()
onceInterrupt = do
  event <- newEmptyMVar
  withHandler S.sigINT (S.CatchOnce (putMVar event ())) $ E.mask $ \restore -> do
    ready
    restore (takeMVar event)
    result <- E.try (restore (do
      putStrLn "signal-first"
      hFlush stdout
      threadDelay 60000000)) :: IO (Either E.AsyncException ())
    case result of
      Left E.UserInterrupt -> putStrLn "signal-once"
      _ -> error "second SIGINT did not use the restored runtime default"

quitDefault :: Bool -> IO ()
quitDefault once = do
  event <- newEmptyMVar
  let handler = if once then S.CatchOnce (putMVar event ()) else S.Default
  withHandler S.sigQUIT handler $ do
    ready
    if once then do
      takeMVar event
      putStrLn "signal-first"
      hFlush stdout
    else return ()
    threadDelay 60000000
    error "SIGQUIT Default did not terminate the child"

ignoreBoth :: IO ()
ignoreBoth = withHandler S.sigINT S.Ignore $ withHandler S.sigQUIT S.Ignore $ do
  ready
  line <- getLine
  if line == "continue" then putStrLn "signal-ignored"
  else error "unexpected signal-controller input"

signalMode :: [String] -> IO Bool
signalMode args = case args of
  ["signal-checks"] -> signalChecks >> putStrLn "signals-ok" >> return True
  ["signal-idle-int"] -> idleCallback S.sigINT >> return True
  ["signal-idle-quit"] -> idleCallback S.sigQUIT >> return True
  ["signal-throw"] -> throwCallback >> return True
  ["signal-builtin-int"] -> interruptDefault False >> return True
  ["signal-default-int"] -> interruptDefault True >> return True
  ["signal-some-async"] -> interruptSomeAsync >> return True
  ["signal-some-exception"] -> interruptSomeException >> return True
  ["signal-once-int"] -> onceInterrupt >> return True
  ["signal-default-quit"] -> quitDefault False >> return True
  ["signal-once-quit"] -> quitDefault True >> return True
  ["signal-ignore"] -> ignoreBoth >> return True
  _ -> return False
