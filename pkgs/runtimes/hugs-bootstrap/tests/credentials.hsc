#include <sys/socket.h>
module Main where
main = print ((#const sizeof(struct ucred)) > (0 :: Int))
