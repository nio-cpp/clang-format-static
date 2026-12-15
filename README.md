# clang-format-static

Statically linked [clang-format](https://clang.llvm.org/docs/ClangFormat.html) built from the official LLVM sources, one release per major version. Use it to format code with exactly the same version on every developer machine and in CI, instead of whatever the system happens to provide.

Not affiliated with the LLVM Project.

| Platform | Release asset |
|----------|---------------|
| Linux x86_64 | `clang-format-<version>-linux-x86_64` |
| Linux aarch64 | `clang-format-<version>-linux-aarch64` |
| macOS arm64 | `clang-format-<version>-macos-arm64` |
| Windows x86_64 | `clang-format-<version>-windows-x86_64.exe` |

## Install

Linux:

```bash
version=21.1.8 platform=linux-x86_64     # or linux-aarch64
url=https://github.com/nio-cpp/clang-format-static/releases/download/v$version
curl -fsSLO "$url/clang-format-$version-$platform" -O "$url/SHA256SUMS"
grep "clang-format-$version-$platform\$" SHA256SUMS | sha256sum -c -
mkdir -p ~/.local/bin
install -m 755 "clang-format-$version-$platform" ~/.local/bin/clang-format-${version%%.*}
```

macOS:

```bash
version=21.1.8 platform=macos-arm64
url=https://github.com/nio-cpp/clang-format-static/releases/download/v$version
curl -fsSLO "$url/clang-format-$version-$platform" -O "$url/SHA256SUMS"
grep "clang-format-$version-$platform\$" SHA256SUMS | shasum -a 256 -c -
xattr -d com.apple.quarantine "clang-format-$version-$platform" 2>/dev/null   # clear the quarantine attribute
mkdir -p ~/.local/bin
install -m 755 "clang-format-$version-$platform" ~/.local/bin/clang-format-${version%%.*}
```

Windows (PowerShell):

```powershell
$v = '21.1.8'
$dir = "$env:LOCALAPPDATA\Programs\clang-format"
New-Item -ItemType Directory -Force $dir | Out-Null
Invoke-WebRequest "https://github.com/nio-cpp/clang-format-static/releases/download/v$v/clang-format-$v-windows-x86_64.exe" -OutFile "$dir\clang-format-$($v.Split('.')[0]).exe"
```

Commands for every platform and checksum verification: [docs/install.md](docs/install.md).

## Documentation

- [docs/install.md](docs/install.md): manual installation on every platform and verification of the download.
- [docs/platforms.md](docs/platforms.md): supported systems and what is linked statically.
- [docs/maintaining.md](docs/maintaining.md): building, adding a version, pull requests and releases.

LLVM is distributed under the Apache License 2.0 with LLVM Exceptions. The binaries are built from its unmodified sources.
