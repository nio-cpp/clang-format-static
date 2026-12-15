# Installation

Every block downloads a [release](https://github.com/nio-cpp/clang-format-static/releases), checks its SHA256 and installs two names: `clang-format-<major>` (use it in scripts and CI, nothing shadows it) and `clang-format`, a link to it.

Set `v` to the version you pin. A rebuild of an already released version is published as the tag `v<version>-<revision>` (for example `v23.1.8-2`); asset names keep only the version, so put the revision into `r` (empty for the first release).

## Linux

Set `r=2` for `v23.1.8-2`, and `p=linux-aarch64` on ARM.

```bash
v=23.1.8 r= p=linux-x86_64
u=https://github.com/nio-cpp/clang-format-static/releases/download/v$v${r:+-$r}
curl -fsSLO "$u/clang-format-$v-$p" -O "$u/SHA256SUMS"
grep "clang-format-$v-$p\$" SHA256SUMS | sha256sum -c -
sudo install -m 755 "clang-format-$v-$p" /usr/local/bin/clang-format-${v%%.*}
sudo ln -sf clang-format-${v%%.*} /usr/local/bin/clang-format
```

Without root, use `~/.local/bin` (create it, it must be in `PATH`) and drop `sudo`.

## macOS

Set `r=2` for `v23.1.8-2`. The quarantine attribute is cleared with `xattr`, and `/usr/local/bin` may not exist on Apple Silicon, hence `mkdir -p`.

```bash
v=23.1.8 r= p=macos-arm64
u=https://github.com/nio-cpp/clang-format-static/releases/download/v$v${r:+-$r}
curl -fsSLO "$u/clang-format-$v-$p" -O "$u/SHA256SUMS"
grep "clang-format-$v-$p\$" SHA256SUMS | shasum -a 256 -c -
xattr -d com.apple.quarantine "clang-format-$v-$p" 2>/dev/null
sudo mkdir -p /usr/local/bin
sudo install -m 755 "clang-format-$v-$p" /usr/local/bin/clang-format-${v%%.*}
sudo ln -sf clang-format-${v%%.*} /usr/local/bin/clang-format
```

## Windows

PowerShell, Windows 10 and newer. The link needs administrator rights, so a UAC prompt appears:

```powershell
$v = '23.1.8'; $r = ''                    # $r = '2' for v23.1.8-2
$major = $v.Split('.')[0]
$dir = "$env:LOCALAPPDATA\Programs\clang-format"
$file = "clang-format-$v-windows-x86_64.exe"
$url = "https://github.com/nio-cpp/clang-format-static/releases/download/v$v$(if ($r) { "-$r" })"
New-Item -ItemType Directory -Force $dir | Out-Null
curl.exe -fsSLo "$dir\$file" "$url/$file"
curl.exe -fsSLo "$dir\SHA256SUMS" "$url/SHA256SUMS"
$hash = (Get-FileHash "$dir\$file" -Algorithm SHA256).Hash.ToLower()
if ((Get-Content "$dir\SHA256SUMS") -notcontains "$hash  $file") { throw "SHA256 mismatch" }
Move-Item -Force "$dir\$file" "$dir\clang-format-$major.exe"
Remove-Item "$dir\clang-format.exe" -Force -ErrorAction SilentlyContinue
Start-Process powershell -Verb RunAs -Wait -ArgumentList "-NoProfile -Command New-Item -ItemType SymbolicLink -Path '$dir\clang-format.exe' -Target '$dir\clang-format-$major.exe'"
```

No UAC? Copy instead of the link (copy again when the default version changes):

```powershell
Copy-Item -Force "$dir\clang-format-$major.exe" "$dir\clang-format.exe"
```

Add the directory to the user `PATH` (new terminals), in front of the other user entries:

```powershell
$path = [Environment]::GetEnvironmentVariable('Path', 'User')
if ($path -notlike "*$dir*") { [Environment]::SetEnvironmentVariable('Path', "$dir;$path", 'User') }
```

Windows searches the system `PATH` first and the user one after it, so a `clang-format` from a system-wide LLVM or Visual Studio wins over `clang-format` installed here, whatever the order inside the user `PATH`. `clang-format-<major>` has no such conflict, so call it in scripts. To make plain `clang-format` resolve to this build, remove the other one from the system `PATH` or put the directory into the system `PATH` (administrator rights) in front of it. `Get-Command clang-format -All` in the checks below shows which one wins.

## Checks

Which commit and run built a file (GitHub attestation):

```bash
gh attestation verify "clang-format-$v-$p" --repo nio-cpp/clang-format-static
```

Which binary is picked up from `PATH`:

On Linux and macOS:

```bash
which clang-format && clang-format --version
```

On Windows:

```powershell
Get-Command clang-format -All | Format-Table Source; clang-format --version
```

`clangd` formats with its own built-in clang-format version, not with the binary above.
