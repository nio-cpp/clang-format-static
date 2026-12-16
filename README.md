# clang-format-static

Statically linked [clang-format](https://clang.llvm.org/docs/ClangFormat.html) built from the official LLVM sources, one release per major version. Use it to format code with exactly the same version on every machine and in CI, instead of whatever the system provides.

Not affiliated with the LLVM Project.

| Platform | Release asset |
|----------|---------------|
| Linux x86_64 | `clang-format-<version>-linux-x86_64` |
| Linux aarch64 | `clang-format-<version>-linux-aarch64` |
| macOS arm64 | `clang-format-<version>-macos-arm64` |
| macOS x86_64 | `clang-format-<version>-macos-x86_64` |
| macOS universal (arm64 + x86_64) | `clang-format-<version>-macos-universal` |
| Windows x86_64 | `clang-format-<version>-windows-x86_64.exe` |

Releases are immutable. Installation commands for every platform (installs `clang-format-<major>` and a `clang-format` link to it): [docs/install.md](docs/install.md). Supported systems: [docs/platforms.md](docs/platforms.md). Building and releasing: [docs/maintaining.md](docs/maintaining.md).

LLVM is distributed under the Apache License 2.0 with LLVM Exceptions. The binaries are built from its unmodified sources.
