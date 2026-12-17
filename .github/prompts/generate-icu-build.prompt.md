---
mode: agent
description: Generate the ICU 75.1 cross-platform build repository from scratch
---

# Build the ICU 75.1 build repository

Create a complete repository that downloads ICU 75.1 and builds its ICU4C
libraries for the targets below. Implement the working files, not just a plan.
Start by inspecting the current workspace and its conventions. In an empty
workspace, create the required structure; in an existing workspace, preserve
unrelated user changes and reuse or carefully update existing files.

## Required targets

| Target | Build host/environment | Compiler defaults |
| --- | --- | --- |
| `LAX` | Linux amd64 Docker container using Intel oneAPI | `icx` / `icpx` |
| `AL6` | Linux arm64 Docker container using GCC | `gcc` / `g++` |
| `M64` | Native macOS host; do not emulate macOS with Linux Docker | `clang` / `clang++` |

Use the `release-75-1` tag from `https://github.com/unicode-org/icu.git`
(ICU version 75.1). Fetch it shallowly into `third_party/icu` only when needed.
Reuse that checkout only if its current `HEAD` is exactly the expected tag;
otherwise fail clearly without altering the user's checkout. Install each
target to `build/install/<TARGET>`.

## Required repository files

- `scripts/build-icu.sh`: strict-mode Bash build entrypoint supporting
  `LAX`, `AL6`, `M64`, `--in-container LAX|AL6`, and `--help`.
- `containers/lax/Dockerfile` and its oneAPI environment entrypoint script.
- `containers/al6/Dockerfile` for the ARM64 GCC environment.
- `scripts/setup-docker.ps1`: Windows 10/11 setup for WSL2, Ubuntu,
  Docker Desktop, and both build images.
- `.gitignore` and `.dockerignore` that exclude generated build output,
  downloaded ICU sources, and the Git metadata from Docker build context as
  appropriate.
- `README.md`: prerequisites, target/build table, setup and build commands,
  output locations, source tag behavior, environment-variable overrides, and
  platform limitations.

Follow existing project conventions if any are present. Keep scripts
maintainable and fail with actionable messages on invalid targets, missing
Docker/images, unsupported hosts, and failed setup commands. Do not silently
ignore errors.

## Build script behavior

- Resolve the project root relative to the script so it works from any current
  directory.
- For Docker targets, require the relevant image variable, verify Docker is
  available, and run with the target platform, project mounted at `/work`,
  `/work` as the working directory, and the same script invoked in
  `--in-container` mode.
- Default Docker platforms to `linux/amd64` for LAX and `linux/arm64` for AL6.
- Pass compiler overrides into the container. Support `LAX_CC`, `LAX_CXX`,
  `AL6_CC`, and `AL6_CXX`; use the compiler defaults listed above.
- Support `M64_CC` and `M64_CXX` for the native macOS build. Reject M64 when
  not running on macOS and reject M64 in container mode.
- Allow `JOBS` to control parallel `make`; otherwise use the available
  processor count with a safe fallback.
- Configure ICU from `icu4c/source/runConfigureICU`, then run parallel `make`
  and `make install` using the target-specific install prefix.
- Keep target-specific environment settings isolated; do not require Docker
  for M64.

## Windows setup behavior

- Require Windows PowerShell 5.1+, Windows 10/11, and an elevated session.
- Ask for confirmation before installing software or downloading/building
  large images.
- Detect missing WSL2, Linux distribution, Docker Desktop, Docker CLI, and
  unavailable Docker engine; explain the next action and exit or return
  cleanly when a restart or first-run setup is needed.
- Build and tag `icu-build-lax:local` for `linux/amd64` and
  `icu-build-al6:local` for `linux/arm64` (use buildx and load the image for
  the latter).
- Check native command exit codes explicitly.
- Document that users run the Bash build script from WSL and set
  `LAX_IMAGE=icu-build-lax:local` and `AL6_IMAGE=icu-build-al6:local`.
- Mention that the Intel oneAPI container is large and has a license users
  should review before use.

## Validation and delivery

After implementation, inspect the resulting diff and run the lightest useful
checks available in the environment (for example Bash syntax validation and
the script's help/invalid-argument paths). Do not attempt a full ICU build
unless the required host, Docker image, and resources are available. Report
which checks ran and any environmental limitations. Keep the implementation
focused on this repository; do not add unrelated features or dependencies.
