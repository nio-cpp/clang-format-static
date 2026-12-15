#!/usr/bin/env bash
# Собирает статический clang-format из официального тарболла LLVM.
#
#   scripts/build.sh <версия> <платформа> <рабочий-каталог>
#
# Платформы: linux-x86_64, linux-aarch64, macos-arm64, windows-x86_64.
# Результат: <рабочий-каталог>/dist/clang-format-<версия>-<платформа>[.exe]
# и рядом файл с суффиксом .sha256.
#
# Переменные окружения:
#   JOBS     число параллельных задач (по умолчанию — число ядер)
#   SCCACHE  если задана, компиляторы запускаются через sccache
set -euo pipefail

version=${1:?версия LLVM, например 21.1.8}
platform=${2:?платформа}
work=${3:?рабочий каталог}

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
mkdir -p "$work"
work=$(cd "$work" && pwd)

sha256_of() {
  if command -v sha256sum >/dev/null; then sha256sum "$1" | cut -d' ' -f1
  else shasum -a 256 "$1" | cut -d' ' -f1; fi
}

expected=$(awk -v v="$version" '$1 == v { print $2 }' "$root/versions.txt")
[ -n "$expected" ] || { echo "версии $version нет в versions.txt" >&2; exit 1; }

tarball="$work/llvm-project-$version.src.tar.xz"
if [ ! -f "$tarball" ]; then
  curl --fail --location --retry 3 --output "$tarball" \
    "https://github.com/llvm/llvm-project/releases/download/llvmorg-$version/llvm-project-$version.src.tar.xz"
fi
actual=$(sha256_of "$tarball")
[ "$actual" = "$expected" ] || { echo "SHA256 не совпал: $actual != $expected" >&2; exit 1; }

src="$work/src"
if [ ! -d "$src/llvm" ]; then
  mkdir -p "$src"
  tar -xf "$tarball" -C "$src" --strip-components=1 \
    "llvm-project-$version.src"/{llvm,clang,cmake,third-party}
fi

flags=(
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
  -DBUILD_SHARED_LIBS=OFF
)

exe=""
case "$platform" in
  linux-*)
    flags+=(-DCMAKE_EXE_LINKER_FLAGS=-static)
    ;;
  macos-arm64)
    flags+=(-DCMAKE_OSX_ARCHITECTURES=arm64 -DCMAKE_OSX_DEPLOYMENT_TARGET=12.0)
    ;;
  windows-x86_64)
    exe=".exe"
    flags+=(
      -DCMAKE_C_COMPILER=cl
      -DCMAKE_CXX_COMPILER=cl
      -DCMAKE_MSVC_RUNTIME_LIBRARY=MultiThreaded
      -DLLVM_USE_CRT_RELEASE=MT
    )
    ;;
  *)
    echo "неизвестная платформа: $platform" >&2; exit 1 ;;
esac

if [ -n "${SCCACHE:-}" ]; then
  flags+=(-DCMAKE_C_COMPILER_LAUNCHER=sccache -DCMAKE_CXX_COMPILER_LAUNCHER=sccache)
fi

build="$work/build"
cmake -S "$src/llvm" -B "$build" -G Ninja "${flags[@]}"
cmake --build "$build" --target clang-format ${JOBS:+-j "$JOBS"}

dist="$work/dist"
out="$dist/clang-format-$version-$platform$exe"
mkdir -p "$dist"
cp "$build/bin/clang-format$exe" "$out"
case "$platform" in
  linux-*)  strip "$out" ;;
  macos-*)  strip -x "$out" ;;
esac

# Проверки готового бинарника.
"$out" --version
printf 'int  main( ){return  0;}\n' | "$out" --style=LLVM | grep -q 'int main() {'
case "$platform" in
  linux-*)
    if ldd "$out" >/dev/null 2>&1; then
      echo "бинарник не статический:" >&2; ldd "$out" >&2; exit 1
    fi ;;
  macos-*)
    # Допустимы только системные библиотеки.
    if otool -L "$out" | tail -n +2 | grep -v -E '/usr/lib/|/System/'; then
      echo "лишние динамические зависимости" >&2; exit 1
    fi
    codesign -v "$out" ;;
esac

(cd "$dist" && sha256_of "$(basename "$out")" | sed "s/\$/  $(basename "$out")/" \
  > "$(basename "$out").sha256")
ls -la "$dist"
