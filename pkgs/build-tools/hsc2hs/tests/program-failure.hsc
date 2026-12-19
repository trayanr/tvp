module ProgramFailure where
#include <stdlib.h>
#let fail = "%s", (exit(13), "")
#fail
