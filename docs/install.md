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

Set `r=2` for `v23.1.8-2`. `macos-universal` runs on Apple Silicon and Intel; `p=macos-arm64` or `p=macos-x86_64` gives a binary for one architecture, half the size (3.4 MB against 6.9 MB). The quarantine attribute is cleared with `xattr`, and `/usr/local/bin` may not exist on Apple Silicon, hence `mkdir -p`.

```bash
v=23.1.8 r= p=macos-universal
u=https://github.com/nio-cpp/clang-format-static/releases/download/v$v${r:+-$r}
curl -fsSLO "$u/clang-format-$v-$p" -O "$u/SHA256SUMS"
grep "clang-format-$v-$p\$" SHA256SUMS | shasum -a 256 -c -
xattr -d com.apple.quarantine "clang-format-$v-$p" 2>/dev/null
sudo mkdir -p /usr/local/bin
sudo install -m 755 "clang-format-$v-$p" /usr/local/bin/clang-format-${v%%.*}
sudo ln -sf clang-format-${v%%.*} /usr/local/bin/clang-format
```

## Windows

PowerShell, Windows 10 and newer. The block asks for administrator rights itself (a UAC prompt, the installation continues in a new window). The binaries go to `C:\Program Files\clang-format`, and that directory is put at the front of the system `PATH`, so `clang-format` resolves to this build and not to an LLVM or Visual Studio installed earlier. Open a new terminal afterwards.

```powershell
$v = '23.1.8'; $r = ''                    # $r = '2' for v23.1.8-2
$script = "`$v = '$v'; `$r = '$r'`n" + @'
$ErrorActionPreference = 'Stop'
$major = $v.Split('.')[0]
$dir = "$env:ProgramFiles\clang-format"
$file = "clang-format-$v-windows-x86_64.exe"
$url = "https://github.com/nio-cpp/clang-format-static/releases/download/v$v$(if ($r) { "-$r" })"
New-Item -ItemType Directory -Force $dir | Out-Null
curl.exe -fsSLo "$dir\$file" "$url/$file"
curl.exe -fsSLo "$dir\SHA256SUMS" "$url/SHA256SUMS"
$hash = (Get-FileHash "$dir\$file" -Algorithm SHA256).Hash.ToLower()
if ((Get-Content "$dir\SHA256SUMS") -notcontains "$hash  $file") { throw "SHA256 mismatch" }
Move-Item -Force "$dir\$file" "$dir\clang-format-$major.exe"
New-Item -ItemType SymbolicLink -Force -Path "$dir\clang-format.exe" -Target "$dir\clang-format-$major.exe" | Out-Null
$path = [Environment]::GetEnvironmentVariable('Path', 'Machine')
if (($path -split ';') -notcontains $dir) { [Environment]::SetEnvironmentVariable('Path', "$dir;$path", 'Machine') }
"Installed clang-format-$major in $dir"
'@
$admin = [Security.Principal.WindowsBuiltInRole]::Administrator
if (([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole($admin)) {
  Invoke-Expression $script
} else {
  $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($script))
  Start-Process powershell -Verb RunAs -ArgumentList '-NoProfile', '-NoExit', '-EncodedCommand', $encoded
}
```

The new window stays open to show the result or an error; close it when done.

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
