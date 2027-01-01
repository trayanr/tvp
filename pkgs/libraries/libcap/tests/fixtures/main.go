package main

import (
	"log"
	"os"
	"syscall"

	"kernel.org/pub/linux/libs/security/libcap/cap"
	"kernel.org/pub/linux/libs/security/libcap/psx"
)

func main() {
	set, err := cap.FromText("cap_chown=ep")
	if err != nil {
		log.Fatal(err)
	}
	if got := set.String(); got != "cap_chown=ep" {
		log.Fatalf("unexpected capability set %q", got)
	}
	pid, _, errno := psx.Syscall3(syscall.SYS_GETPID, 0, 0, 0)
	if errno != 0 || pid != uintptr(os.Getpid()) {
		log.Fatalf("unexpected process ID %d: %v", pid, errno)
	}
}
