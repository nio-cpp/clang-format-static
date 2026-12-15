# Platforms

| Platform | Minimum OS | What is linked statically |
|----------|------------|---------------------------|
| Linux x86_64 | any distribution with a modern kernel | everything (musl), no glibc dependency |
| Linux aarch64 | same | everything (musl) |
| macOS arm64 | macOS 11 | everything except libc++ and libSystem, which come from the system |
| macOS x86_64 | macOS 10.15 | same |
| macOS universal | macOS 11 on arm64, 10.15 on Intel | the two binaries above joined with `lipo` |
| Windows x86_64 | Windows 10 | static CRT (`/MT`), no Visual C++ Redistributable needed |

Windows 7 and 8 are not supported: LLVM dropped Windows 7 in version 16, and the standard library of current MSVC requires a newer system. Windows ARM is not built.

CI checks that the binary runs, formats a test snippet and has no unexpected dynamic dependencies: `ldd` on Linux, `otool -L` and `codesign -v` on macOS, `dumpbin /dependents` on Windows (no dynamic CRT). Running on old OS versions is not tested; the minimum versions above follow from the build settings and the LLVM documentation.

Versions are built from the official LLVM tarballs, one per major version (the last patch release). The list with hashes is in [versions.txt](../versions.txt).
