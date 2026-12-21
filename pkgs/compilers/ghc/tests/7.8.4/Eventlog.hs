module Main where

import Control.Monad (unless)
import Data.Binary.Get
import qualified Data.ByteString.Lazy as Bytes
import Data.Word (Word16, Word32)
import System.Environment (getArgs)

marker :: Word32 -> Get ()
marker expected = do
  actual <- getWord32be
  unless (actual == expected) (fail "eventlog marker")

eventTypes :: Get [(Word16, Word16)]
eventTypes = do
  next <- getWord32be
  if next == 0x68657465 then return [] else do
    unless (next == 0x65746200) (fail "event type marker")
    tag <- getWord16be
    size <- getWord16be
    descriptionLength <- getWord32be
    skip (fromIntegral descriptionLength)
    extensionLength <- getWord32be
    skip (fromIntegral extensionLength)
    marker 0x65746500
    rest <- eventTypes
    return ((tag, size) : rest)

events :: [(Word16, Word16)] -> Int -> Get [Word16]
events types capabilities = do
  tag <- getWord16be
  if tag == 0xffff then do
    empty <- isEmpty
    unless empty (fail "data after eventlog end")
    return []
   else do
    _ <- getWord64be
    if tag == 17 then do
      -- 7.8.4 advertises and writes the actual 16-bit capability count.
      unless (lookup tag types == Just 2) (fail "eventlog startup payload size")
      count <- getWord16be
      unless (fromIntegral count == capabilities) (fail "eventlog capabilities")
     else if tag == 45 then do
      -- 7.8 emits one unconditional CAP_CREATE context event per capability.
      unless (lookup tag types == Just 2) (fail "eventlog capability payload size")
      cap <- getWord16be
      unless (fromIntegral cap < capabilities) (fail "eventlog capability identifier")
     else case lookup tag types of
       Just 0xffff -> getWord16be >>= skip . fromIntegral
       Just size -> skip (fromIntegral size)
       Nothing -> fail "event tag missing from header"
    rest <- events types capabilities
    return (tag : rest)

eventlog :: Int -> Get [Word16]
eventlog capabilities = do
  marker 0x68647262
  marker 0x68657462
  types <- eventTypes
  -- The installed 7.8 writer and header agree on 32-bit thread IDs;
  -- this repair is already upstream and must not be copied from 6.12.
  unless (lookup 0 types == Just 4 && lookup 1 types == Just 4)
    (fail "eventlog thread ID payload size")
  marker 0x68647265
  marker 0x64617462
  events types capabilities

main = do
  [path, capabilities] <- getArgs
  bytes <- Bytes.readFile path
  let tags = runGet (eventlog (read capabilities)) bytes
  -- EventLogFormat.h: startup/capability context, thread creation/run,
  -- forced GC start/end. Parsing consumes all payloads and the end marker.
  if length tags > 5 && all (`elem` tags) [17, 45, 0, 1, 9, 10]
      && length (filter (== 45) tags) == read capabilities
    then putStrLn "ghc-eventlog-ok"
    else error "installed eventlog lacks scheduling or forced GC events"
