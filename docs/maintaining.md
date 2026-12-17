# Maintaining

## Building locally

```bash
cmake -DLLVM_VERSION=21.1.8 -DPLATFORM=linux-x86_64 -DWORK_DIR=work -P cmake/build.cmake
```

Requires CMake 3.25+, Ninja and a C++ compiler (MSVC on Windows). The script downloads the LLVM tarball, checks its SHA256 against [versions.txt](../versions.txt), builds only the `clang-format` target, verifies the result and puts it into `work/dist/` together with a `.sha256` file. A static Linux build needs static `libc` and `libstdc++` (on Fedora the packages `glibc-static` and `libstdc++-static`); CI builds in an Alpine (musl) container.

Environment variables: `JOBS` is the number of parallel jobs, `SCCACHE` launches compilers through sccache.

## Adding a version

1. Take the last patch release of the needed major version from the [LLVM releases](https://github.com/llvm/llvm-project/releases).
2. Add the line `<version> <sha256 of llvm-project-<version>.src.tar.xz>` to `versions.txt`. Compute the hash of the downloaded file and compare it with the release page.
3. Open a pull request with the `full-build` label: the versions you added or changed are built on all platforms (see below).
4. After the merge run the `release` workflow with this version and `publish`.

Only the major version is pinned: patch releases of LLVM hardly change formatting, so versions are not bumped for every patch.

## Pull requests

The full build on all five platforms runs only for pull requests with a label:

- `full-build`: versions added or changed in `versions.txt` (the newest one if the file is not touched);
- `all-versions`: every version from `versions.txt`. Use it when the build script or CI changes.

The `gate` status of the latest commit is:

- `pending`: no label yet, or the build is running;
- `success`: the build passed on every platform;
- `failure`: the build failed.

A pull request that changes only documentation (`docs/**` and `*.md`) gets `success` at once, without a label and without a build. A pull request can be merged only when `gate` is `success`. A new commit restarts the build; removing the label after a success does not change the status. A build takes about half an hour.

## Release

The `release` workflow (manual run) builds the given version on all platforms (the `macos-universal` binary is the two macOS ones joined with `lipo`); with `publish` it also creates the release `v<version>` with the binaries, `SHA256SUMS` and attestations.

Releases are immutable: published files and tags are never replaced or deleted, because consumers pin the SHA256 of the binary. If a build has to be redone (for example after a fix in the build script), run the workflow again with the `revision` input (`2`, `3`, ...): it publishes `v<version>-<revision>` with a new hash, and consumers move to it with an ordinary change of their pin. The workflow fails if the tag already exists.

## Reusing builds

A finished binary is kept in the Actions cache under a key from `cmake/cache-key.cmake`: the build script, the files of its platform (`cmake/platforms/`), the line of the version in `versions.txt`, and the toolchain the runner reports (Windows: MSVC and SDK, macOS: Xcode and SDK, Linux: the digest of the image). A later run with the same key skips the build of that platform and takes the binary from the cache. So a change to `cmake/platforms/macos-arm64.cmake` rebuilds macOS arm64 only, a new platform builds only itself, and a runner image with a new compiler rebuilds the platform on it. The caches of a pull request are visible to this pull request and to the base branch.

The caches of a pull request are not visible to the release (a release runs on `main`). After a merge `promote.yml` takes the artifacts of the last successful build of that pull request and, for every platform whose key on `main` equals the key the pull request was built with (`cachekey-<platform>.txt`), saves the binary into the cache of `main`. A release finds it there and builds only what is missing; `rebuild` builds everything. Reused binaries are attested by the release workflow although they were built in the run of the pull request; the notes give the run of each build.

Every build leaves `buildinfo-<platform>.txt` (toolchain, runner image); the release notes list them, so that a consumer who wants to reproduce a binary knows the compiler and the SDK.

## What is pinned in CI

- the Linux build image (`alpine`), by digest;
- the Windows compiler and SDK: Visual Studio Build Tools 17.14.47 (MSVC 14.44) and Windows SDK 10.0.26100.0, from a fixed-version bootstrapper;
- third-party actions, by commit SHA;
- runner labels (`ubuntu-24.04`, `macos-15`, `macos-15-intel`, `windows-2025`) and the ninja version.

Not pinned: Xcode and the SDK of the macOS runner. They are part of the cache key and are listed in the release notes.

The macOS arm64 build (and the `lipo` step) runs on the runner named by the repository variable `MACOS_ARM64_RUNNER`, `macos-15` when it is not set. GitHub's hosted arm64 macOS runners are often unavailable, so the variable points at a self-hosted Mac (`tart-macos-arm64`, see [ci-runners](https://github.com/nio-cpp/ci-runners)). `MACOS_X86_64_RUNNER` does the same for the x86_64 build: a self-hosted arm64 Mac builds it by cross-compiling (the tools run under Rosetta 2), so no Intel machine is needed. The image has to give the same hash as the hosted one: compare `image.lock` with the `macos-15` image before relying on a release from it.

The `windows-2025` image changes its MSVC without notice (the hash of the same commit changed after such an update), and a pinned toolset folder (`14.44.35207`) is not enough: Visual Studio updates the compiler inside it (`19.44.35207`, `19.44.35230`, ...). So `build.yml` installs Visual Studio Build Tools from the fixed-version bootstrapper of one release (17.14.47, its URL and SHA256 are in `build.yml`; Microsoft lists them in the [release history](https://learn.microsoft.com/visualstudio/releases/2022/release-history)), with the compiler, the ATL headers (LLVM's PDB support includes `atlbase.h`) and the SDK. It takes about a minute and only when the platform is built. To move to another release, change `VS_VERSION`, `VS_BOOTSTRAPPER_URL` and `VS_BOOTSTRAPPER_SHA256` in `build.yml` and `promote.yml`: the cache key and the hash of the binary change. The Linux image is pulled from the ECR mirror and, if that fails, from Docker Hub (`.github/scripts/pull-image.sh`): anonymous pulls are rate limited.

Update these deliberately and check with a build: a newer compiler in the image can break the build of older LLVM versions.
