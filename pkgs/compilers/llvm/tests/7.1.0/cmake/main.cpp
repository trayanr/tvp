#include <llvm/ADT/STLExtras.h>
#include <llvm/IR/LLVMContext.h>
#include <llvm/IR/Module.h>
#include <llvm/IR/ValueMap.h>
#include <cstdio>
#include <vector>

struct ZeroOffsets { unsigned operator()() { return 0; } };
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
  // Force the formerly failing self-swap with the same nested-vector shape
  // as TableGen intrinsic records. Preserve values, then check real sorting.
  std::vector<std::vector<unsigned>> records{{3, 30}, {1, 10}, {2, 20}};
  ZeroOffsets zero;
  llvm::shuffle(records.begin(), records.end(), zero);
  if (records != std::vector<std::vector<unsigned>>{{3, 30}, {1, 10}, {2, 20}})
    return 5;
  llvm::sort(records.begin(), records.end());
  for (unsigned i = 0; i != records.size(); ++i)
    if (records[i] != std::vector<unsigned>{i + 1, (i + 1) * 10}) return 6;
  std::puts("llvm71-cmake-ok");
}
