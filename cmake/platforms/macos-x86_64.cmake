# macos-x86_64: deployment target 10.15.
set(platform_exe "")
set(platform_flags -DCMAKE_OSX_ARCHITECTURES=x86_64 -DCMAKE_OSX_DEPLOYMENT_TARGET=10.15)

function(platform_package out)
  execute_process(COMMAND strip -x "${out}" COMMAND_ERROR_IS_FATAL ANY)
  # The arm64 linker signs its output, the x86_64 one leaves the binary unsigned.
  execute_process(COMMAND codesign -v "${out}" RESULT_VARIABLE signed OUTPUT_QUIET ERROR_QUIET)
  if(NOT signed EQUAL 0)
    execute_process(COMMAND codesign --force -s - "${out}" COMMAND_ERROR_IS_FATAL ANY)
  endif()
endfunction()

function(platform_verify out name)
  execute_process(COMMAND otool -L "${out}" OUTPUT_VARIABLE libs COMMAND_ERROR_IS_FATAL ANY)
  string(REGEX REPLACE "^[^\n]*\n" "" libs "${libs}")   # first line is the file name
  string(REGEX REPLACE "\t(/usr/lib/|/System/)[^\n]*\n?" "" extra "${libs}")
  string(STRIP "${extra}" extra)
  if(NOT extra STREQUAL "")
    message(FATAL_ERROR "unexpected dynamic dependencies:\n${extra}")
  endif()
  execute_process(COMMAND codesign -v "${out}" COMMAND_ERROR_IS_FATAL ANY)
endfunction()
