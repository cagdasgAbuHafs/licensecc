# PowerShell script to build licensecc as static library for MSVC
# This script builds only the licensecc library (not the tests or lccgen)
# No external dependencies needed on Windows

param(
    [string]$BuildType = "Release",
    [string]$Architecture = "x64",
    [string]$VisualStudioVersion = "17 2022",  # default to VS2022
    [string]$BoostRoot = "D:\local\boost_1_79_0",
    [string]$ProjectName = "licenseControl"
)

$ErrorActionPreference = "Stop"

# Get script directory
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$buildDir = Join-Path $scriptDir "build"
$installDir = Join-Path $scriptDir "install"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "licensecc Static Library Build (MSVC)" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Visual Studio: $VisualStudioVersion"
Write-Host "Build Type: $BuildType"
Write-Host "Architecture: $Architecture"
Write-Host "Build Dir: $buildDir"
Write-Host "Install Dir: $installDir"

# Create build directory if it doesn't exist
if (-not (Test-Path $buildDir)) {
    New-Item -ItemType Directory -Path $buildDir -Force | Out-Null
    Write-Host "Created build directory" -ForegroundColor Green
}

# Clean build directory for fresh build
Write-Host "Cleaning build directory..." -ForegroundColor Yellow
Remove-Item $buildDir\* -Recurse -Force -ErrorAction SilentlyContinue

# Change to build directory
Push-Location $buildDir

try {
    Write-Host "`n[1/3] Configuring CMake..." -ForegroundColor Yellow
    
    # Configure for MSVC with static library
    cmake .. `
        -G "Visual Studio $VisualStudioVersion" `
        -A $Architecture `
        -DLCC_PROJECT_NAME="$ProjectName" `
        -DSTATIC_RUNTIME=1 `
        -DBUILD_TESTING=OFF `
        -DENABLE_TESTING=OFF `
        -DBOOST_ROOT="$BoostRoot" `
        -DBOOST_INCLUDEDIR="$BoostRoot" `
        -DBOOST_LIBRARYDIR="$BoostRoot\stage\lib" `
        -DCMAKE_INSTALL_PREFIX=$installDir
    
    if ($LASTEXITCODE -ne 0) {
        throw "CMake configuration failed"
    }
    
    Write-Host "[1/3] CMake configuration completed successfully" -ForegroundColor Green
    
    Write-Host "`n[2/3] Building..." -ForegroundColor Yellow
    
    # Build
    cmake --build . --config $BuildType
    
    if ($LASTEXITCODE -ne 0) {
        throw "Build failed"
    }
    
    Write-Host "[2/3] Build completed successfully" -ForegroundColor Green
    
    Write-Host "`n[3/3] Installing..." -ForegroundColor Yellow
    
    # Install
    cmake --install . --config $BuildType --prefix $installDir
    
    if ($LASTEXITCODE -ne 0) {
        throw "Installation failed"
    }
    
    Write-Host "[3/3] Installation completed successfully" -ForegroundColor Green

    Write-Host "`n========================================" -ForegroundColor Cyan
    Write-Host "Build completed successfully!" -ForegroundColor Green
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "`nLibrary location: $installDir"
    Write-Host "Include: $installDir\include"
    Write-Host "Libraries: $installDir\lib"
    
} catch {
    Write-Host "`nBuild failed: $_" -ForegroundColor Red
    exit 1
} finally {
    Pop-Location
}
