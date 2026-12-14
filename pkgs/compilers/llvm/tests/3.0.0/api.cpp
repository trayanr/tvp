// Exercise the installed LLVM 3.0 C API and both explicit execution engines.
// This C++98 fixture is linked unchanged against static components and libLLVM.
#include <llvm-c/Analysis.h>
#include <llvm-c/Core.h>
#include <llvm-c/ExecutionEngine.h>
#include <llvm-c/Target.h>
#include <llvm/ADT/PointerUnion.h>

#include <cstdio>

namespace {

struct First { int value; };
struct Second { int value; };
struct Third { int value; };

bool check_pointer_union() {
  First first = {1};
  Second second = {2};
  Third third = {3};
  llvm::PointerUnion3<First *, Second *, Third *> pointer(&first);
  if (!pointer.is<First *>() || pointer.is<Second *>() ||
      pointer.is<Third *>() || pointer.get<First *>() != &first ||
      pointer.dyn_cast<Second *>() != 0)
    return false;
  pointer = &second;
  if (!pointer.is<Second *>() || pointer.is<First *>() ||
      pointer.is<Third *>() || pointer.get<Second *>() != &second ||
      pointer.dyn_cast<First *>() != 0)
    return false;
  pointer = &third;
  return pointer.is<Third *>() && !pointer.is<First *>() &&
         !pointer.is<Second *>() && pointer.get<Third *>() == &third &&
         pointer.dyn_cast<First *>() == 0;
}

class Program {
public:
  explicit Program(const char *name)
      : context_(LLVMContextCreate()),
        module_(LLVMModuleCreateWithNameInContext(name, context_)), engine_(0),
        function_(0) {}

  ~Program() {
    // In LLVM 3.0 the engine takes ownership only after successful creation.
    if (engine_)
      LLVMDisposeExecutionEngine(engine_);
    else if (module_)
      LLVMDisposeModule(module_);
    LLVMContextDispose(context_);
  }

  bool construct() {
    LLVMTypeRef result_type = LLVMInt32TypeInContext(context_);
    LLVMTypeRef function_type = LLVMFunctionType(result_type, 0, 0, 0);
    function_ = LLVMAddFunction(module_, "answer", function_type);
    LLVMBasicBlockRef block =
        LLVMAppendBasicBlockInContext(context_, function_, "entry");
    LLVMBuilderRef builder = LLVMCreateBuilderInContext(context_);
    LLVMPositionBuilderAtEnd(builder, block);
    LLVMBuildRet(builder, LLVMConstInt(result_type, 42, 0));
    LLVMDisposeBuilder(builder);

    char *message = 0;
    LLVMBool invalid =
        LLVMVerifyModule(module_, LLVMReturnStatusAction, &message);
    if (invalid)
      std::fprintf(stderr, "LLVM 3.0 module verification failed: %s\n",
                   message ? message : "no diagnostic");
    if (message)
      LLVMDisposeMessage(message);
    return invalid == 0;
  }

  bool execute(bool use_jit) {
    char *message = 0;
    LLVMBool failed;
    if (use_jit)
      failed = LLVMCreateJITCompilerForModule(&engine_, module_, 2, &message);
    else
      failed = LLVMCreateInterpreterForModule(&engine_, module_, &message);
    if (failed)
      std::fprintf(stderr, "LLVM 3.0 %s creation failed: %s\n",
                   use_jit ? "JIT" : "interpreter",
                   message ? message : "no diagnostic");
    if (message)
      LLVMDisposeMessage(message);
    if (failed)
      return false;

    module_ = 0; // The successful engine now owns this module.
    LLVMGenericValueRef result = LLVMRunFunction(engine_, function_, 0, 0);
    if (!result) {
      std::fprintf(stderr, "LLVM 3.0 %s returned no generic value\n",
                   use_jit ? "JIT" : "interpreter");
      return false;
    }
    unsigned long long answer = LLVMGenericValueToInt(result, 0);
    LLVMDisposeGenericValue(result);
    if (answer != 42) {
      std::fprintf(stderr, "LLVM 3.0 %s did not return 42\n",
                   use_jit ? "JIT" : "interpreter");
      return false;
    }
    return true;
  }

private:
  Program(const Program &);
  Program &operator=(const Program &);

  LLVMContextRef context_;
  LLVMModuleRef module_;
  LLVMExecutionEngineRef engine_;
  LLVMValueRef function_;
};

bool check_engine(bool use_jit) {
  // Each engine receives a fresh module/context, with no cross-engine ownership.
  Program program(use_jit ? "llvm30-jit" : "llvm30-interpreter");
  return program.construct() && program.execute(use_jit);
}

} // namespace

int main() {
  if (!check_pointer_union()) {
    std::fprintf(stderr, "LLVM 3.0 PointerUnion3 accessors failed\n");
    return 1;
  }
  LLVMLinkInJIT();
  LLVMLinkInInterpreter();
  if (LLVMInitializeNativeTarget()) {
    std::fprintf(stderr, "LLVM 3.0 native target initialization failed\n");
    return 1;
  }
  if (!check_engine(true) || !check_engine(false))
    return 1;
  std::puts("llvm30-development-ok");
  return 0;
}
