package main

import (
	"fmt"
	llvm "llvm.org/llvm/bindings/go/llvm"
)

func main() {
	m := llvm.NewModule("tvp-installed-binding")
	defer m.Dispose()
	if llvm.Int32Type().IntTypeWidth() != 32 {
		panic("LLVM C API type-width mismatch")
	}
	fmt.Println("llvm71-go-ok")
}
