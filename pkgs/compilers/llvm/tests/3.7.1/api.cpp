// Installed LLVM3.7 SDK: MCJIT, ORC's MCJIT replacement and FFI interpreter.
#include <llvm-c/Analysis.h>
#include <llvm-c/Core.h>
#include <llvm-c/ExecutionEngine.h>
#include <llvm-c/Target.h>
#include <llvm/ExecutionEngine/JITEventListener.h>
#include <llvm/IR/Module.h>
#if TVP_LLVM_ORC
#include <llvm/ExecutionEngine/OrcMCJITReplacement.h>
#include <llvm/ExecutionEngine/SectionMemoryManager.h>
#else
#include <llvm/ExecutionEngine/MCJIT.h>
#endif
#include <cstdio>
#include <cstdlib>
#include <cstdint>
#include <memory>
#include <string>

bool run(bool interpret) {
  LLVMContextRef context = LLVMContextCreate();
  LLVMModuleRef module = LLVMModuleCreateWithNameInContext("tvp-llvm37", context);
  LLVMTypeRef resultType = LLVMInt32TypeInContext(context);
  LLVMTypeRef args[] = { resultType };
  LLVMValueRef external = LLVMAddFunction(module, "abs", LLVMFunctionType(resultType, args, 1, 0));
  LLVMValueRef function = LLVMAddFunction(module, "answer", LLVMFunctionType(resultType, nullptr, 0, 0));
  LLVMBasicBlockRef block = LLVMAppendBasicBlockInContext(context, function, "entry");
  LLVMBuilderRef builder = LLVMCreateBuilderInContext(context);
  LLVMPositionBuilderAtEnd(builder, block);
  LLVMValueRef values[] = { LLVMConstInt(resultType, static_cast<unsigned>(-42), 1) };
  LLVMBuildRet(builder, LLVMBuildCall(builder, external, values, 1, "positive"));
  LLVMDisposeBuilder(builder);
  char *error = nullptr;
  if (LLVMVerifyModule(module, LLVMReturnStatusAction, &error)) {
    std::fprintf(stderr, "%s\n", error ? error : "invalid LLVM module");
    if (error) LLVMDisposeMessage(error);
    LLVMDisposeModule(module);
    LLVMContextDispose(context);
    return false;
  }
  if (error) LLVMDisposeMessage(error);
  error = nullptr;
  LLVMExecutionEngineRef engine = nullptr;
  std::string engineError;
  LLVMBool failed;
  if (interpret) {
    failed = LLVMCreateInterpreterForModule(&engine, module, &error);
  } else {
#if TVP_LLVM_ORC
    // The 3.7 C API always selects ordinary MCJIT. Use the original C++
    // selector so both the static and shared consumers exercise ORC itself.
    llvm::EngineBuilder engineBuilder{std::unique_ptr<llvm::Module>(llvm::unwrap(module))};
    engineBuilder.setEngineKind(llvm::EngineKind::JIT)
                 .setErrorStr(&engineError)
                 .setOptLevel(llvm::CodeGenOpt::Default);
    engineBuilder.setUseOrcMCJITReplacement(true);
    // As in upstream lli, ORC requires an explicit allocator and resolver;
    // unlike ordinary MCJIT, this source era does not supply their defaults.
    engineBuilder.setMCJITMemoryManager(
        std::unique_ptr<llvm::RTDyldMemoryManager>(new llvm::SectionMemoryManager()));
    engine = llvm::wrap(engineBuilder.create());
    failed = engine == nullptr;
#else
    LLVMMCJITCompilerOptions options;
    LLVMInitializeMCJITCompilerOptions(&options, sizeof(options));
    options.OptLevel = 2;
    failed = LLVMCreateMCJITCompilerForModule(&engine, module, &options, sizeof(options), &error);
#endif
  }
  if (failed) {
    std::fprintf(stderr, "%s\n", error ? error :
                 (engineError.empty() ? "execution engine creation failed" : engineError.c_str()));
    if (error) LLVMDisposeMessage(error);
    // Every engine-creation path above consumed the module, even on failure.
    LLVMContextDispose(context);
    return false;
  }
  if (error) LLVMDisposeMessage(error);
  int (*nativeAbs)(int) = &std::abs;
  LLVMAddGlobalMapping(engine, external, reinterpret_cast<void *>(nativeAbs));
  bool good;
  if (interpret) {
    LLVMGenericValueRef answer = LLVMRunFunction(engine, function, 0, nullptr);
    good = answer && LLVMGenericValueToInt(answer, 0) == 42;
    if (answer) LLVMDisposeGenericValue(answer);
  } else {
    uint64_t address = LLVMGetFunctionAddress(engine, "answer");
    good = address && reinterpret_cast<int (*)()>(static_cast<uintptr_t>(address))() == 42;
  }
  LLVMDisposeExecutionEngine(engine);
  LLVMContextDispose(context);
  return good;
}

int main() {
  LLVMLinkInInterpreter();
#if TVP_LLVM_ORC
  LLVMLinkInOrcMCJITReplacement();
#else
  LLVMLinkInMCJIT();
#endif
  if (LLVMInitializeNativeTarget() || LLVMInitializeNativeAsmPrinter()) return 3;
  std::unique_ptr<llvm::JITEventListener> events(llvm::JITEventListener::createIntelJITEventListener());
  if (!events) return 4;
  if (!run(false) || !run(true)) return 5;
  std::puts("llvm37-execution-ok");
  return 0;
}
