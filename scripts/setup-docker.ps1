#requires -Version 5.1

$ErrorActionPreference = 'Stop'

function Assert-LastNativeCommandSucceeded {
    param([string]$Description)

    if ($LASTEXITCODE -ne 0) {
        throw "$Description failed with exit code $LASTEXITCODE."
    }
}

if ($env:OS -ne 'Windows_NT') {
    throw 'This setup script is for Windows 10/11.'
}

$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = [Security.Principal.WindowsPrincipal]::new($identity)
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    throw 'Open PowerShell with Run as administrator, then run this script again.'
}

$confirmation = Read-Host 'This will install/enable Docker Desktop and WSL2 as needed, and download/build two container images (about 5 GB). Continue? [y/N]'
if ($confirmation -notmatch '^(y|yes)$') {
    Write-Output 'Setup cancelled.'
    exit 0
}

$wsl = Get-Command wsl.exe -ErrorAction SilentlyContinue
if (-not $wsl) {
    throw 'WSL is unavailable. Update Windows, then install WSL with: wsl --install --no-distribution'
}

& $wsl.Source --version *> $null
if ($LASTEXITCODE -ne 0) {
    Write-Output 'Installing/updating WSL2. Restart Windows if prompted, then rerun this script.'
    & $wsl.Source --install --no-distribution
    Assert-LastNativeCommandSucceeded 'WSL installation'
    exit 0
}

$distributions = @(& $wsl.Source --list --quiet 2>$null | Where-Object { $_.Trim() })
if ($distributions.Count -eq 0) {
    Write-Output 'Installing Ubuntu for the project build shell. Complete Ubuntu first-run setup, then rerun this script.'
    & $wsl.Source --install --distribution Ubuntu
    Assert-LastNativeCommandSucceeded 'Ubuntu installation'
    exit 0
}

$dockerDesktop = Join-Path $env:ProgramFiles 'Docker\Docker\Docker Desktop.exe'
$dockerCli = Join-Path $env:ProgramFiles 'Docker\Docker\resources\bin\docker.exe'

if (-not (Test-Path $dockerDesktop)) {
    $winget = Get-Command winget.exe -ErrorAction SilentlyContinue
    if (-not $winget) {
        throw 'winget is not installed. Install App Installer from Microsoft Store, then rerun this script.'
    }

    & $winget.Source install --id Docker.DockerDesktop --exact --source winget `
        --accept-package-agreements --accept-source-agreements
    Assert-LastNativeCommandSucceeded 'Docker Desktop installation'
}

if (-not (Test-Path $dockerCli)) {
    $dockerCommand = Get-Command docker.exe -ErrorAction SilentlyContinue
    if ($dockerCommand) {
        $dockerCli = $dockerCommand.Source
    } else {
        throw 'Docker CLI was not found after installation. Restart Windows and rerun this script.'
    }
}

& $dockerCli info *> $null
if ($LASTEXITCODE -ne 0) {
    Write-Output 'Docker Desktop is installed but its engine is not ready.'
    Write-Output 'Start Docker Desktop from the Start menu, finish first-run setup, then rerun this script.'
    exit 0
}

$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$laxDockerfile = Join-Path $projectRoot 'containers\lax\Dockerfile'
$al6Dockerfile = Join-Path $projectRoot 'containers\al6\Dockerfile'

Write-Output 'Building the LAX Intel oneAPI image (linux/amd64)...'
& $dockerCli build --platform linux/amd64 --file $laxDockerfile --tag icu-build-lax:local $projectRoot
Assert-LastNativeCommandSucceeded 'LAX image build'

Write-Output 'Building the AL6 ARM64 GCC image (linux/arm64)...'
& $dockerCli buildx build --platform linux/arm64 --load `
    --file $al6Dockerfile --tag icu-build-al6:local $projectRoot
Assert-LastNativeCommandSucceeded 'AL6 image build'

Write-Output ''
Write-Output 'Docker is ready. Image names:'
Write-Output '  LAX_IMAGE=icu-build-lax:local'
Write-Output '  AL6_IMAGE=icu-build-al6:local'
Write-Output 'Run scripts/build-icu.sh from WSL, setting these variables in that WSL shell.'
