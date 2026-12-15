# clang-format-static

Statically linked [clang-format](https://clang.llvm.org/docs/ClangFormat.html)
binaries built from the official LLVM release tarballs, one release per LLVM version.

The goal is a pinned formatter: every developer and every CI job runs exactly the same
`clang-format` version, regardless of the OS or the distribution's package.
Different versions format code slightly differently, so "whatever is installed" makes
format checks flaky.

This project is not affiliated with the LLVM Project.

## Platforms

| Platform         | Asset suffix       | Notes                                    |
|------------------|--------------------|------------------------------------------|
| Linux x86_64     | `linux-x86_64`     | fully static (musl), runs on any distro  |
| Linux aarch64    | `linux-aarch64`    | fully static (musl)                      |
| macOS arm64      | `macos-arm64`      | ad-hoc signed, only system libraries     |
| Windows x86_64   | `windows-x86_64`   | static CRT, `.exe`                       |

## Usage

Pin the version and the checksum, and download the asset directly:

```sh
version=21.1.8
platform=linux-x86_64
curl -fsSLO "https://github.com/nio-cpp/clang-format-static/releases/download/v$version/clang-format-$version-$platform"
curl -fsSL "https://github.com/nio-cpp/clang-format-static/releases/download/v$version/SHA256SUMS" \
  | grep "clang-format-$version-$platform\$" | sha256sum -c -
chmod +x "clang-format-$version-$platform"
```

Provenance of every asset can be checked with GitHub attestations:

```sh
gh attestation verify "clang-format-$version-$platform" --repo nio-cpp/clang-format-static
```

On macOS use `shasum -a 256 -c` instead of `sha256sum -c`. A file downloaded with a browser
gets a quarantine attribute; remove it with `xattr -d com.apple.quarantine <file>`
(`curl` and `gh` do not set it).

### Editors and clangd

`clangd` formats code with the `clang-format` library built into it, not with an external
binary, so on-save formatting can differ from the pinned version. Either disable
formatting in the editor and run the pinned binary, or use a `clangd` of the same version.

## Building

```sh
cmake -DLLVM_VERSION=<version> -DPLATFORM=<platform> -DWORK_DIR=<dir> -P cmake/build.cmake
```

Requires CMake 3.25+, Ninja and a C++ toolchain (MSVC on Windows). The script
downloads the tarball, verifies it against [`versions.txt`](versions.txt), builds only the
`clang-format` target, and checks that the result runs and has no unexpected dynamic
dependencies.

Pull requests need the `full-build` label: it runs the full build and the required `gate` check passes
only when the build of the latest commit succeeded. The `release` workflow (manual dispatch) builds all
platforms and, with `publish`
enabled, creates the release `v<version>` with the binaries, `SHA256SUMS` and attestations.

## Adding a version

1. Add `<version> <sha256 of llvm-project-<version>.src.tar.xz>` to `versions.txt`.
   Take the hash from the downloaded official tarball and compare it with the LLVM release page.
2. Run the `build` workflow with that version and `publish` enabled.

## License

The LLVM Project is distributed under the Apache License 2.0 with LLVM Exceptions.
The binaries here are built from its unmodified sources.
