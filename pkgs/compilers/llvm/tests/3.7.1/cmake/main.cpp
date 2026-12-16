#include <llvm/IR/LLVMContext.h>
#include <llvm/IR/Module.h>
#include <cstdio>
int main() {
  llvm::LLVMContext context;
  llvm::Module module("installed-cmake-sdk", context);
  if (module.getModuleIdentifier() != "installed-cmake-sdk") return 1;
  std::puts("llvm37-cmake-ok");
}
