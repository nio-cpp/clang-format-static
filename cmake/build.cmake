# Builds a statically linked clang-format from the official LLVM release tarball.
#
#   cmake -DLLVM_VERSION=<version> -DPLATFORM=<platform> -DWORK_DIR=<dir> -P cmake/build.cmake
#
# Platforms: linux-x86_64, linux-aarch64, macos-arm64, macos-x86_64, windows-x86_64.
# Result: <WORK_DIR>/dist/clang-format-<version>-<platform>[.exe] and a .sha256 file next to it.
#
# Environment:
#   JOBS     number of parallel jobs (default: ninja's choice)
#   SCCACHE  if set, compilers are launched through sccache
cmake_minimum_required(VERSION 3.25)

foreach(name LLVM_VERSION PLATFORM WORK_DIR)
  if(NOT DEFINED ${name})
    message(FATAL_ERROR "${name} is not set")
  endif()
endforeach()

get_filename_component(root "${CMAKE_CURRENT_LIST_DIR}/.." ABSOLUTE)
get_filename_component(work "${WORK_DIR}" ABSOLUTE)

# Expected tarball hash from versions.txt.
set(expected "")
string(REPLACE "." "\\." version_re "${LLVM_VERSION}")
file(STRINGS "${root}/versions.txt" lines)
foreach(line IN LISTS lines)
  if(line MATCHES "^${version_re} ([0-9a-f]+)$")
    set(expected "${CMAKE_MATCH_1}")
  endif()
endforeach()
if(expected STREQUAL "")
  message(FATAL_ERROR "version ${LLVM_VERSION} is not listed in versions.txt")
endif()

# Download and verify.
set(tarball "${work}/llvm-project-${LLVM_VERSION}.src.tar.xz")
set(url "https://github.com/llvm/llvm-project/releases/download/llvmorg-${LLVM_VERSION}/llvm-project-${LLVM_VERSION}.src.tar.xz")
if(EXISTS "${tarball}")
  file(SHA256 "${tarball}" actual)
  if(NOT actual STREQUAL expected)
    file(REMOVE "${tarball}")
  endif()
endif()
if(NOT EXISTS "${tarball}")
  message(STATUS "Downloading ${url}")
  file(DOWNLOAD "${url}" "${tarball}" EXPECTED_HASH SHA256=${expected} TLS_VERIFY ON STATUS download_status)
  list(GET download_status 0 download_code)
  if(NOT download_code EQUAL 0)
    file(REMOVE "${tarball}")
    message(FATAL_ERROR "download failed: ${download_status}")
  endif()
endif()

# Extract only what clang-format needs.
set(top "llvm-project-${LLVM_VERSION}.src")
set(src "${work}/src/${top}")
if(NOT EXISTS "${src}/llvm/CMakeLists.txt")
  message(STATUS "Extracting")
  file(ARCHIVE_EXTRACT INPUT "${tarball}" DESTINATION "${work}/src"
       PATTERNS "${top}/llvm/*" "${top}/clang/*" "${top}/cmake/*" "${top}/third-party/*"
                "${top}/libc/*")  # LLVM 23+ configures against libc/ (llvm-libc-common-utilities)
endif()

set(flags
  -DCMAKE_BUILD_TYPE=Release
  -DLLVM_ENABLE_PROJECTS=clang
  -DLLVM_TARGETS_TO_BUILD=
  -DLLVM_INCLUDE_TESTS=OFF
  -DLLVM_INCLUDE_EXAMPLES=OFF
  -DLLVM_INCLUDE_BENCHMARKS=OFF
  -DLLVM_INCLUDE_DOCS=OFF
  -DCLANG_INCLUDE_TESTS=OFF
  -DCLANG_INCLUDE_DOCS=OFF
  -DLLVM_ENABLE_ASSERTIONS=OFF
  -DLLVM_ENABLE_ZLIB=OFF
  -DLLVM_ENABLE_ZSTD=OFF
  -DLLVM_ENABLE_LIBXML2=OFF
  -DLLVM_ENABLE_TERMINFO=OFF
  -DLLVM_ENABLE_LIBEDIT=OFF
  -DLLVM_ENABLE_PLUGINS=OFF
  -DLLVM_PARALLEL_LINK_JOBS=1
  # Without this LLVM embeds the git revision of the repository around the sources, i.e. of this one:
  # the binary would depend on the commit it was built from.
  -DLLVM_APPEND_VC_REV=OFF
  -DBUILD_SHARED_LIBS=OFF)

set(exe "")
if(PLATFORM MATCHES "^linux-")
  list(APPEND flags -DCMAKE_EXE_LINKER_FLAGS=-static)
elseif(PLATFORM STREQUAL "macos-arm64")
  list(APPEND flags -DCMAKE_OSX_ARCHITECTURES=arm64 -DCMAKE_OSX_DEPLOYMENT_TARGET=11.0)
elseif(PLATFORM STREQUAL "macos-x86_64")
  list(APPEND flags -DCMAKE_OSX_ARCHITECTURES=x86_64 -DCMAKE_OSX_DEPLOYMENT_TARGET=10.15)
elseif(PLATFORM STREQUAL "windows-x86_64")
  set(exe ".exe")
  list(APPEND flags
    -DCMAKE_C_COMPILER=cl
    -DCMAKE_CXX_COMPILER=cl
    -DCMAKE_MSVC_RUNTIME_LIBRARY=MultiThreaded
    -DLLVM_USE_CRT_RELEASE=MT
    # /Brepro: the PE timestamp and the debug GUID come from the content, not from the clock
    -DCMAKE_EXE_LINKER_FLAGS=/Brepro)
else()
  message(FATAL_ERROR "unknown platform: ${PLATFORM}")
endif()

if(DEFINED ENV{SCCACHE})
  list(APPEND flags -DCMAKE_C_COMPILER_LAUNCHER=sccache -DCMAKE_CXX_COMPILER_LAUNCHER=sccache)
endif()

set(build "${work}/build")
execute_process(COMMAND "${CMAKE_COMMAND}" -S "${src}/llvm" -B "${build}" -G Ninja ${flags}
                COMMAND_ERROR_IS_FATAL ANY)

set(build_args --build "${build}" --target clang-format)
if(DEFINED ENV{JOBS})
  list(APPEND build_args -j $ENV{JOBS})
endif()
execute_process(COMMAND "${CMAKE_COMMAND}" ${build_args} COMMAND_ERROR_IS_FATAL ANY)

# Package.
set(dist "${work}/dist")
set(name "clang-format-${LLVM_VERSION}-${PLATFORM}${exe}")
set(out "${dist}/${name}")
file(MAKE_DIRECTORY "${dist}")
file(COPY_FILE "${build}/bin/clang-format${exe}" "${out}" ONLY_IF_DIFFERENT)
if(PLATFORM MATCHES "^linux-")
  execute_process(COMMAND strip "${out}" COMMAND_ERROR_IS_FATAL ANY)
elseif(PLATFORM MATCHES "^macos-")
  execute_process(COMMAND strip -x "${out}" COMMAND_ERROR_IS_FATAL ANY)
  # The arm64 linker signs its output, the x86_64 one leaves the binary unsigned.
  execute_process(COMMAND codesign -v "${out}" RESULT_VARIABLE signed OUTPUT_QUIET ERROR_QUIET)
  if(NOT signed EQUAL 0)
    execute_process(COMMAND codesign --force -s - "${out}" COMMAND_ERROR_IS_FATAL ANY)
  endif()
endif()

# Smoke checks.
execute_process(COMMAND "${out}" --version OUTPUT_VARIABLE version_output COMMAND_ERROR_IS_FATAL ANY)
message(STATUS "${version_output}")
if(version_output MATCHES "[0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f][0-9a-f]")
  message(FATAL_ERROR "the version string contains a revision, the build is not reproducible: ${version_output}")
endif()

file(WRITE "${work}/format-input.cpp" "int  main( ){return  0;}\n")
execute_process(COMMAND "${out}" --style=LLVM
                INPUT_FILE "${work}/format-input.cpp"
                OUTPUT_VARIABLE formatted
                COMMAND_ERROR_IS_FATAL ANY)
if(NOT formatted STREQUAL "int main() { return 0; }\n")
  message(FATAL_ERROR "unexpected formatting result: '${formatted}'")
endif()

if(PLATFORM MATCHES "^linux-")
  # ldd succeeds only for dynamically linked executables.
  execute_process(COMMAND ldd "${out}" RESULT_VARIABLE ldd_result OUTPUT_QUIET ERROR_QUIET)
  if(ldd_result EQUAL 0)
    message(FATAL_ERROR "${name} is not static")
  endif()
elseif(PLATFORM MATCHES "^macos-")
  execute_process(COMMAND otool -L "${out}" OUTPUT_VARIABLE libs COMMAND_ERROR_IS_FATAL ANY)
  string(REGEX REPLACE "^[^\n]*\n" "" libs "${libs}")   # first line is the file name
  string(REGEX REPLACE "\t(/usr/lib/|/System/)[^\n]*\n?" "" extra "${libs}")
  string(STRIP "${extra}" extra)
  if(NOT extra STREQUAL "")
    message(FATAL_ERROR "unexpected dynamic dependencies:\n${extra}")
  endif()
  execute_process(COMMAND codesign -v "${out}" COMMAND_ERROR_IS_FATAL ANY)
elseif(PLATFORM MATCHES "^windows-")
  # The CRT must be linked statically: no Visual C++ Redistributable on the target machine.
  execute_process(COMMAND dumpbin /dependents "${out}" OUTPUT_VARIABLE dependents COMMAND_ERROR_IS_FATAL ANY)
  message(STATUS "Dependents:\n${dependents}")
  if(dependents MATCHES "(vcruntime|msvcp|ucrtbase|api-ms-win-crt)")
    message(FATAL_ERROR "${name} depends on a dynamic CRT")
  endif()
endif()

file(SHA256 "${out}" hash)
file(WRITE "${out}.sha256" "${hash}  ${name}\n")
message(STATUS "Built ${out}")
message(STATUS "SHA256 ${hash}")
