<#
.SYNOPSIS
    Builds xinput1_4.dll (generic LARP mod loader) and mods\xstore-durables.dll
    (opt-in XStore durable compatibility plugin) into dist\.

.DESCRIPTION
    Auto-detects a working C toolchain and builds both DLLs. Tries, in order:
      1. MSVC from Visual Studio Build Tools / Visual Studio (cl.exe + link.exe)
      2. LLVM (clang-cl.exe + lld-link.exe), e.g. from "winget install LLVM.LLVM"
    MSVC headers/libs are located automatically via vswhere. No hardcoded paths,
    no portable SDK required.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File build.ps1
#>
param(
    [string]$OutDir = (Join-Path $PSScriptRoot 'dist')
)
$ErrorActionPreference = 'Stop'

$root = $PSScriptRoot
$modsOut = Join-Path $OutDir 'mods'
New-Item -ItemType Directory -Force -Path $OutDir, $modsOut | Out-Null

function Find-InPath($name) {
    $cmd = Get-Command $name -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    return $null
}

# --- Locate LLVM (clang-cl + lld-link) --------------------------------------
function Find-LlvmBin {
    foreach ($candidate in @(
        'C:\Program Files\LLVM\bin',
        'C:\Program Files (x86)\LLVM\bin',
        "$env:LOCALAPPDATA\Programs\LLVM\bin"
    )) {
        if (Test-Path (Join-Path $candidate 'clang-cl.exe')) { return $candidate }
    }
    # Fall back to PATH
    $clang = Find-InPath 'clang-cl.exe'
    if ($clang) { return (Split-Path $clang -Parent) }
    return $null
}

# --- Locate MSVC headers/libs via vswhere -----------------------------------
function Find-MsvcDirs {
    $vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
    if (-not (Test-Path $vswhere)) { return $null }
    $installPath = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath 2>$null
    if (-not $installPath) { return $null }

    $msvcBase = Get-ChildItem "$installPath\VC\Tools\MSVC" -Directory -ErrorAction SilentlyContinue |
        Sort-Object Name -Descending | Select-Object -First 1
    if (-not $msvcBase) { return $null }

    $kitsBase = "${env:ProgramFiles(x86)}\Windows Kits\10"
    $sdkBase = Get-ChildItem "$kitsBase\Include" -Directory -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -match '^\d+\.\d+' } |
        Sort-Object { [version]$_.Name } -Descending | Select-Object -First 1
    if (-not $sdkBase) { return $null }

    $msvcInc = Join-Path $msvcBase.FullName 'include'
    $msvcLib = Join-Path $msvcBase.FullName 'lib\x64'
    $sdkInc = $sdkBase.FullName
    $sdkLib = "$kitsBase\Lib\$($sdkBase.Name)"

    return @{
        INCLUDE = "$msvcInc;$sdkInc\ucrt;$sdkInc\um;$sdkInc\shared"
        LIB     = "$msvcLib;$sdkLib\um\x64;$sdkLib\ucrt\x64"
    }
}

# --- Pick a toolchain ------------------------------------------------------
$cc = $null
$link = $null

$clOnPath = Find-InPath 'cl.exe'
$linkOnPath = Find-InPath 'link.exe'
if ($clOnPath -and $linkOnPath) {
    $cc = $clOnPath
    $link = $linkOnPath
    Write-Host "Using MSVC on PATH: $cc"
} else {
    $llvmBin = Find-LlvmBin
    if (-not $llvmBin) {
        throw @'
No C toolchain found. Install one of these and re-run:

  1. LLVM (easiest):     winget install LLVM.LLVM
  2. Visual Studio Build Tools with the "Desktop development with C++" workload.

Then run this script again:  powershell -ExecutionPolicy Bypass -File build.ps1
'@
    }
    $dirs = Find-MsvcDirs
    if (-not $dirs) {
        throw "Found LLVM at $llvmBin but could not locate MSVC headers/libs via vswhere. Install the 'Desktop development with C++' workload (Visual Studio Build Tools) and re-run."
    }
    $env:INCLUDE = $dirs.INCLUDE
    $env:LIB = $dirs.LIB
    $cc = Join-Path $llvmBin 'clang-cl.exe'
    $link = Join-Path $llvmBin 'lld-link.exe'
    Write-Host "Using LLVM: $llvmBin"
    Write-Host "Using MSVC headers/libs: $($dirs.LIB.Split(';')[0])"
}

if (-not (Test-Path $cc)) { throw "Compiler not found: $cc" }
if (-not (Test-Path $link)) { throw "Linker not found: $link" }

# --- Build -----------------------------------------------------------------
# 1. Loader (xinput1_4.dll)
$loaderObj = Join-Path $OutDir 'loader.obj'
$loaderDll = Join-Path $OutDir 'xinput1_4.dll'
& $cc /nologo /O2 /MT /W4 /WX- /c (Join-Path $root 'loader\loader.c') "/Fo$loaderObj"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $link /nologo /DLL "/DEF:$(Join-Path $root 'loader\xinput1_4.def')" "/OUT:$loaderDll" $loaderObj kernel32.lib libcmt.lib libvcruntime.lib libucrt.lib
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

# 2. Opt-in compatibility plugin (mods\xstore-durables.dll)
$modObj = Join-Path $modsOut 'xstore_durables.obj'
$modDll = Join-Path $modsOut 'xstore-durables.dll'
& $cc /nologo /O2 /MT /W4 /WX- /c (Join-Path $root 'mods\xstore-durables\xstore_durables.c') "/Fo$modObj"
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
& $link /nologo /DLL "/OUT:$modDll" $modObj kernel32.lib libcmt.lib libvcruntime.lib libucrt.lib
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

# Copy example config and clean build intermediates
Copy-Item -Force (Join-Path $root 'config\durables.example.txt') (Join-Path $modsOut 'durables.example.txt')
Remove-Item -Force -ErrorAction SilentlyContinue $loaderObj, $modObj, (Join-Path $OutDir 'xinput1_4.exp'), (Join-Path $OutDir 'xinput1_4.lib'), (Join-Path $modsOut 'xstore-durables.exp'), (Join-Path $modsOut 'xstore-durables.lib')

Write-Host ""
Write-Host "Built successfully:"
Write-Host "  $loaderDll ($((Get-Item $loaderDll).Length) bytes)"
Write-Host "  $modDll ($((Get-Item $modDll).Length) bytes)"
Write-Host ""
Write-Host "Next: copy xinput1_4.dll next to larp.exe, and"
Write-Host "      mods\xstore-durables.dll + a durables.txt (rename from"
Write-Host "      durables.example.txt and add your Store IDs) into bin\mods\."
