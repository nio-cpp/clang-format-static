# Cache key of a finished binary: it changes when anything that can change the binary changes.
#
#   cmake -DLLVM_VERSION=<v> -DPLATFORM=<p> -DFINGERPRINT=<toolchain> -P cmake/cache-key.cmake
#
# The key covers the build script and the files of this platform only (a change for macOS does not
# rebuild Linux), the line of this version in versions.txt, and FINGERPRINT: what build.yml reports
# about the toolchain on the runner (compiler, SDK, image digest). A runner image that moves to a new
# compiler gives a new key. The key is printed and, in GitHub Actions, written to $GITHUB_OUTPUT.
cmake_minimum_required(VERSION 3.25)

foreach(name LLVM_VERSION PLATFORM FINGERPRINT)
  if(NOT DEFINED ${name})
    message(FATAL_ERROR "${name} is not set")
  endif()
endforeach()

get_filename_component(root "${CMAKE_CURRENT_LIST_DIR}/.." ABSOLUTE)
if(PLATFORM MATCHES "^linux-")
  set(platform_file linux)
else()
  set(platform_file "${PLATFORM}")
endif()

set(material "key-format-1\n${PLATFORM}\n${LLVM_VERSION}\n${FINGERPRINT}\n")
foreach(file cmake/build.cmake cmake/platforms/${platform_file}.cmake)
  if(NOT EXISTS "${root}/${file}")
    message(FATAL_ERROR "${file} does not exist")
  endif()
  file(SHA256 "${root}/${file}" file_hash)
  string(APPEND material "${file} ${file_hash}\n")
endforeach()

string(REPLACE "." "\\." version_re "${LLVM_VERSION}")
file(STRINGS "${root}/versions.txt" lines)
foreach(line IN LISTS lines)
  if(line MATCHES "^${version_re} ")
    string(APPEND material "versions.txt ${line}\n")
  endif()
endforeach()

string(SHA256 digest "${material}")
string(SUBSTRING "${digest}" 0 32 digest)
set(key "binary-${PLATFORM}-${LLVM_VERSION}-${digest}")
message(STATUS "Key material:\n${material}")
message(STATUS "key=${key}")
if(DEFINED ENV{GITHUB_OUTPUT})
  file(APPEND "$ENV{GITHUB_OUTPUT}" "key=${key}\n")
endif()
