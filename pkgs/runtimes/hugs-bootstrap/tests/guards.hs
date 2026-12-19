module Main where

parse s
  | [(n, "")] <- reads s = (n :: Int)
  | otherwise = -1

scoped :: Int -> Int
scoped n
  | Just x <- Just (n + 1), let y = x + delta, y > 0 = y
  | otherwise = 0
  where delta = 2

failed :: Maybe Int -> Int
failed v
  | Just x <- v, error "failed pattern evaluated next qualifier" = x
  | otherwise = 7

sequenced :: Maybe Int -> Int
sequenced v
  | Just x <- v, let y = x + 2, Just z <- Just (y * 3), z == 18 = z
  | otherwise = 0

caseGuard :: Maybe Int -> Int
caseGuard v = case v of
  m | Just x <- m, let y = x + 1, y > 2 -> y
  _ -> 0

plain :: Int -> Int
plain n
  | n > 0 = n
  | otherwise = 9

short :: Int
short
  | False, error "Boolean qualifier not short-circuited" = 1
  | otherwise = 2

main = print
  [ parse "12", parse "bad", scoped 2, failed Nothing
  , sequenced (Just 4), caseGuard (Just 3), caseGuard Nothing
  , plain 0, plain 5, short
  ]
