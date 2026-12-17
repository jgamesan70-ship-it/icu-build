# ICU 75.1 builds

This project downloads the ICU 75.1 source and builds ICU4C libraries for:

| Target | Build environment | Default compiler |
| --- | --- | --- |
| `LAX` | Linux/Intel oneAPI compiler container | `icx` / `icpx` |
| `AL6` | Linux ARM64/GCC container | `gcc` / `g++` |
| `M64` | Native macOS | Apple Clang |

`LAX` and `AL6` use Docker images. `M64` must run on a macOS host; standard
Linux Docker cannot provide a macOS build environment.

## Requirements

- Git
- Docker for `LAX` and `AL6`
- macOS with Xcode command-line tools for `M64`

On Windows, `scripts/setup-docker.ps1` installs Docker Desktop (if needed) and
builds the LAX and AL6 images. Run it from an elevated PowerShell window; it
may enable WSL2 and request a Windows restart. The script downloads the Intel
oneAPI image (about 4 GB) and an ARM64 GCC image. Review Intel's oneAPI
[container license](https://github.com/intel/oneapi-containers/tree/master/licensing)
before using that image. If no WSL Linux distribution is installed, the
script installs Ubuntu and asks you to complete its first-run username setup.

## Build

After setup, open a WSL terminal in this project and run:

```sh
export LAX_IMAGE=icu-build-lax:local
export AL6_IMAGE=icu-build-al6:local

./scripts/build-icu.sh LAX
./scripts/build-icu.sh AL6
./scripts/build-icu.sh M64 # Run on macOS
```

The target-specific install prefixes are `build/install/LAX`,
`build/install/AL6`, and `build/install/M64`. Each contains the installed
headers and libraries.

The build downloads the `release-75-1` tag from
`https://github.com/unicode-org/icu` into `third_party/icu`. Existing source
checkouts are reused only when their `HEAD` is exactly that tag.

### Overrides

| Variable | Default | Purpose |
| --- | --- | --- |
| `LAX_IMAGE` | (required) | Docker image containing the Linux Intel compiler |
| `AL6_IMAGE` | (required) | Docker image containing ARM64 Linux GCC |
| `LAX_PLATFORM` | `linux/amd64` | Docker platform for the LAX image |
| `AL6_PLATFORM` | `linux/arm64` | Docker platform for the AL6 image |
| `LAX_CC` / `LAX_CXX` | `icx` / `icpx` | LAX C and C++ compiler commands |
| `AL6_CC` / `AL6_CXX` | `gcc` / `g++` | AL6 C and C++ compiler commands |
| `JOBS` | number of available processors | Parallel make jobs |

The LAX image uses Intel's LLVM-based oneAPI compiler. Set `JOBS` to limit
parallelism.

Use `./scripts/build-icu.sh --help` to display command usage.

### Windows Docker setup

Run this from an elevated PowerShell window in the project directory:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\scripts\setup-docker.ps1
```

The script requires Windows 10/11 and winget. It enables WSL2 and installs
Ubuntu if needed, then installs Docker Desktop and builds
`icu-build-lax:local` and `icu-build-al6:local`; set `LAX_IMAGE` and
`AL6_IMAGE` in your WSL shell as shown above before invoking the Bash build
script.
