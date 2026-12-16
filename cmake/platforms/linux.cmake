# linux-x86_64, linux-aarch64: static, musl (built in the alpine container of build.yml).
set(platform_exe "")
set(platform_flags -DCMAKE_EXE_LINKER_FLAGS=-static)

function(platform_package out)
  execute_process(COMMAND strip "${out}" COMMAND_ERROR_IS_FATAL ANY)
endfunction()

function(platform_verify out name)
  # ldd succeeds only for dynamically linked executables.
  execute_process(COMMAND ldd "${out}" RESULT_VARIABLE ldd_result OUTPUT_QUIET ERROR_QUIET)
  if(ldd_result EQUAL 0)
    message(FATAL_ERROR "${name} is not static")
  endif()
endfunction()
