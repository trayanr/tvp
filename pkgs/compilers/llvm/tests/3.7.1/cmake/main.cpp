#include <llvm/IR/LLVMContext.h>
#include <llvm/IR/Module.h>
#include <llvm/IR/ValueMap.h>
#include <cstdio>
int main() {
  llvm::LLVMContext context;
  llvm::Module module("installed-cmake-sdk", context);
  if (module.getModuleIdentifier() != "installed-cmake-sdk") return 1;
  // hasMD reports allocated metadata storage, including an empty map.
  llvm::ValueMap<llvm::Value *, int> values;
  if (values.hasMD()) return 2;
  values.MD();
  if (!values.hasMD()) return 3;
  values.clear();
  if (values.hasMD()) return 4;
  std::puts("llvm37-cmake-ok");
}
