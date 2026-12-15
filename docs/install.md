# Installation

Step by step, without scripts. The version is the major number in the file name of the [release](https://github.com/nio-cpp/clang-format-static/releases).

The binary is installed as `clang-format-<major>` so that several versions can live side by side, and `clang-format` is a link to the one used by default.

## Linux

```bash
version=21.1.8
platform=linux-x86_64        # or linux-aarch64
curl -fsSLo clang-format "https://github.com/nio-cpp/clang-format-static/releases/download/v$version/clang-format-$version-$platform"
chmod +x clang-format
sudo cp clang-format /usr/local/bin/clang-format-21
sudo ln -sf clang-format-21 /usr/local/bin/clang-format
clang-format --version
```

Without root (`~/.local/bin` must be in `PATH`):

```bash
mkdir -p ~/.local/bin
cp clang-format ~/.local/bin/clang-format-21
ln -sf clang-format-21 ~/.local/bin/clang-format
```

## macOS

```bash
version=21.1.8
curl -fsSLo clang-format "https://github.com/nio-cpp/clang-format-static/releases/download/v$version/clang-format-$version-macos-arm64"
chmod +x clang-format
xattr -d com.apple.quarantine clang-format 2>/dev/null   # clear the quarantine attribute
sudo mkdir -p /usr/local/bin                              # may not exist on Apple Silicon
sudo cp clang-format /usr/local/bin/clang-format-21
sudo ln -sf clang-format-21 /usr/local/bin/clang-format
clang-format --version
```

## Windows

PowerShell, Windows 10 and newer. Download the binary and make `clang-format.exe` a symlink to it (a UAC prompt appears, creating a symlink needs administrator rights):

```powershell
$v = '21.1.8'
$dir = "$env:LOCALAPPDATA\Programs\clang-format"
New-Item -ItemType Directory -Force $dir | Out-Null
curl.exe -fsSLo "$dir\clang-format-21.exe" "https://github.com/nio-cpp/clang-format-static/releases/download/v$v/clang-format-$v-windows-x86_64.exe"
Remove-Item "$dir\clang-format.exe" -Force -ErrorAction SilentlyContinue   # drop an old file or link
Start-Process powershell -Verb RunAs -Wait -ArgumentList "-NoProfile -Command New-Item -ItemType SymbolicLink -Force -Path '$dir\clang-format.exe' -Target '$dir\clang-format-21.exe'"
```

Without UAC: copy the file instead (copy it again when the default version changes):

```powershell
Remove-Item "$dir\clang-format.exe" -Force -ErrorAction SilentlyContinue
Copy-Item "$dir\clang-format-21.exe" "$dir\clang-format.exe"
```

Add the directory to the user `PATH` (takes effect in new terminals):

```powershell
$path = [Environment]::GetEnvironmentVariable('Path', 'User')
if ($path -notlike "*$dir*") { [Environment]::SetEnvironmentVariable('Path', "$path;$dir", 'User') }
```

## Verification

Download the asset and `SHA256SUMS` from the release, then check the SHA256. Linux:

```bash
version=21.1.8 platform=linux-x86_64
url=https://github.com/nio-cpp/clang-format-static/releases/download/v$version
curl -fsSLO "$url/clang-format-$version-$platform" -O "$url/SHA256SUMS"
grep "clang-format-$version-$platform\$" SHA256SUMS | sha256sum -c -
```

macOS:

```bash
version=21.1.8 platform=macos-arm64
url=https://github.com/nio-cpp/clang-format-static/releases/download/v$version
curl -fsSLO "$url/clang-format-$version-$platform" -O "$url/SHA256SUMS"
grep "clang-format-$version-$platform\$" SHA256SUMS | shasum -a 256 -c -
```

Windows (PowerShell):

```powershell
$file = "clang-format-$v-windows-x86_64.exe"
$expected = (Select-String -Path SHA256SUMS -Pattern ([regex]::Escape($file) + '$')).Line.Split(' ')[0]
$actual = (Get-FileHash $file -Algorithm SHA256).Hash.ToLower()
if ($actual -ne $expected) { throw "SHA256 mismatch: $actual" }
```

Which commit and run built the file (GitHub attestation):

```bash
gh attestation verify clang-format-$version-$platform --repo nio-cpp/clang-format-static
```

Which binary is picked up from `PATH`:

```bash
which clang-format && clang-format --version                                  # Linux, macOS
```

```powershell
Get-Command clang-format -All | Format-Table Source; clang-format --version   # Windows
```

`clangd` formats with its own built-in clang-format version, not with the binary above.
