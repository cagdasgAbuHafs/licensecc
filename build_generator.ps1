# Batch script to build licensecc generator with Boost
# Usage: .\build_generator.ps1

param(
    [string]$BoostRoot = "D:\local\boost_1_79_0",
    [string]$ProjectName = "licenseControl",
    [string]$BoostToolset = "msvc-14.2",
    [string]$CMakeGenerator = "Visual Studio 17 2022",
    [string]$CMakeToolset = "v142",
    [string]$BuildConfig = "Release"
)

# Validate BuildConfig
if ($BuildConfig -notmatch '^(Debug|Release)$') {
    Write-Host "ERROR: BuildConfig must be 'Debug' or 'Release', got '$BuildConfig'" -ForegroundColor Red
    exit 1
}

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Building licensecc Generator"
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "Configuration:" -ForegroundColor Green
Write-Host "  Boost Root: $BoostRoot"
Write-Host "  Boost Toolset: $BoostToolset"
Write-Host "  Project: $ProjectName"
Write-Host "  CMake Generator: $CMakeGenerator"
Write-Host "  CMake Toolset: $CMakeToolset"
Write-Host "  Build Config: $BuildConfig"
Write-Host ""

# Verify Boost exists
if (-not (Test-Path "$BoostRoot" -PathType Container)) {
    Write-Host "ERROR: Boost root not found: $BoostRoot" -ForegroundColor Red
    Write-Host "Please verify Boost installation path." -ForegroundColor Red
    exit 1
}

Write-Host "Verifying Boost libraries..." -ForegroundColor Yellow

$boostLibDir = "$BoostRoot\stage\lib"
if (-not (Test-Path $boostLibDir -PathType Container)) {
    Write-Host "WARNING: Boost lib directory not found at $boostLibDir" -ForegroundColor Yellow
    Write-Host "Checking alternative paths..." -ForegroundColor Yellow
    
    # Try common alternative paths
    $altPaths = @(
        "$BoostRoot\lib64-msvc-14.3",
        "$BoostRoot\lib64-msvc-14.2",
        "$BoostRoot\lib64-msvc-14.1",
        "$BoostRoot\lib",
        "$BoostRoot\lib\Release",
        "$BoostRoot\stage\lib\Release"
    )
    
    foreach ($path in $altPaths) {
        if (Test-Path $path -PathType Container) {
            $boostLibDir = $path
            Write-Host "Found at: $boostLibDir" -ForegroundColor Green
            break
        }
    }
}

# Build command
Write-Host ""
Write-Host "Building with CMake..." -ForegroundColor Yellow
Write-Host ""

$buildDir = "build"
$installDir = "install"

# Clean previous build
if (Test-Path $buildDir -PathType Container) {
    Write-Host "Cleaning previous build..." -ForegroundColor Yellow
    Remove-Item -Recurse -Force $buildDir | Out-Null
}

# Configure with generator
$cmakeArgs = @(
    '-G', $CMakeGenerator,
    '-A', 'x64',
    '-T', $CMakeToolset, # Use v142 toolset for better compatibility with qt6.5 which only supports up to vs2019
    '-DCMAKE_BUILD_TYPE=' + $BuildConfig,
    "-DCMAKE_INSTALL_PREFIX=$installDir",
    "-DBoost_NO_BOOST_CMAKE=ON",
    "-DBOOST_ROOT=$BoostRoot",
    "-DBOOST_INCLUDEDIR=$BoostRoot",
    "-DBOOST_LIBRARYDIR=$boostLibDir",
    '-DLCC_BUILD_GENERATOR=ON',
    "-DLCC_PROJECT_NAME=$ProjectName",
    '-DSTATIC_RUNTIME=ON',
    '-DBUILD_TESTING=OFF',
    '-DENABLE_TESTING=OFF',
    '-B', $buildDir,
    '-S', '.'
)

Write-Host "Configuration command:" -ForegroundColor Gray
Write-Host ("cmake " + ($cmakeArgs -join ' ')) -ForegroundColor Gray
Write-Host ""

try {
    & cmake @cmakeArgs
    if ($LASTEXITCODE -ne 0) {
        Write-Host "CMAKE CONFIGURATION FAILED" -ForegroundColor Red
        exit 1
    }
} catch {
    Write-Host "ERROR running cmake: $_" -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "Building..." -ForegroundColor Yellow

try {
    cmake --build "$buildDir" --config $BuildConfig
    if ($LASTEXITCODE -ne 0) {
        Write-Host "BUILD FAILED" -ForegroundColor Red
        exit 1
    }
} catch {
    Write-Host "ERROR running build: $_" -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "Installing..." -ForegroundColor Yellow

try {
    cmake --install "$buildDir" --config $BuildConfig
    if ($LASTEXITCODE -ne 0) {
        Write-Host "INSTALLATION FAILED" -ForegroundColor Red
        exit 1
    }
} catch {
    Write-Host "ERROR running install: $_" -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Green
Write-Host "Generator Build SUCCESSFUL!"
Write-Host "========================================" -ForegroundColor Green
Write-Host ""

# Verify generator binaries exist
$lccgen = "$installDir\bin\lccgen.exe"
$inspector = "$installDir\bin\$ProjectName\lccinspector.exe"

if (Test-Path $lccgen) {
    Write-Host "✓ lccgen.exe created" -ForegroundColor Green
} else {
    Write-Host "✗ lccgen.exe NOT found" -ForegroundColor Yellow
}

if (Test-Path $inspector) {
    Write-Host "✓ lccinspector.exe created" -ForegroundColor Green
} else {
    Write-Host "✗ lccinspector.exe NOT found" -ForegroundColor Yellow
}

Write-Host ""
Write-Host "Next steps:" -ForegroundColor Cyan
Write-Host "1. Generate keys:"
Write-Host "   .\install\bin\lccgen.exe project initialize -t .\src\templates -n $ProjectName -p .\projects"
Write-Host ""
Write-Host "2. Get hardware fingerprint:"
Write-Host "   .\install\bin\$ProjectName\lccinspector.exe"
Write-Host ""
Write-Host "3. Create hardware-bound license:"
Write-Host "   .\install\bin\lccgen.exe license activate -n $ProjectName -p .\projects -id <fingerprint>"
Write-Host ""
Write-Host "Boost build example:" -ForegroundColor Cyan
Write-Host "   .\bootstrap.bat"
Write-Host "   To build Release only:"
Write-Host "   .\b2 toolset=$BoostToolset address-model=64 variant=release link=static threading=multi install"
Write-Host ""
Write-Host "   To build both Debug and Release (recommended):"
Write-Host "   .\b2 toolset=$BoostToolset address-model=64 variant=debug,release link=static threading=multi install"
