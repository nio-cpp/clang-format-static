# windows-x86_64: MSVC (the environment is set up by build.yml), static CRT.
set(platform_exe ".exe")
set(platform_flags
  -DCMAKE_C_COMPILER=cl
  -DCMAKE_CXX_COMPILER=cl
  -DCMAKE_MSVC_RUNTIME_LIBRARY=MultiThreaded
  -DLLVM_USE_CRT_RELEASE=MT
  # /Brepro: the PE timestamp and the debug GUID come from the content, not from the clock
  -DCMAKE_EXE_LINKER_FLAGS=/Brepro)

function(platform_package out)
endfunction()

function(platform_verify out name)
  # The CRT must be linked statically: no Visual C++ Redistributable on the target machine.
  execute_process(COMMAND dumpbin /dependents "${out}" OUTPUT_VARIABLE dependents COMMAND_ERROR_IS_FATAL ANY)
  message(STATUS "Dependents:\n${dependents}")
  if(dependents MATCHES "(vcruntime|msvcp|ucrtbase|api-ms-win-crt)")
    message(FATAL_ERROR "${name} depends on a dynamic CRT")
  endif()
endfunction()
