<#
.SYNOPSIS
Prepares this PowerShell session to build Sunbird with plain cargo on Windows (MSVC).

.DESCRIPTION
Run it once per session, and again after Cargo.lock moves sunhook-sys:

   .\scripts\setup-windows.ps1
   cargo build --release -p phoenix-loader -p phoenix-inject

It changes only PATH in this session and Cargo's own checkout of sunhook, and
needs neither administrator rights nor Developer Mode.
#>
$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path

# sunhook-sys compiles ShadowHook with clang-cl by name, since MSVC's cl cannot
# assemble its .S files.
if (-not (Get-Command clang-cl -ErrorAction SilentlyContinue)) {
   $found = @()
   $vswhere = Join-Path ${env:ProgramFiles(x86)} "Microsoft Visual Studio\Installer\vswhere.exe"
   if (Test-Path $vswhere) {
      $found += & $vswhere -products * -find "VC\Tools\Llvm\x64\bin\clang-cl.exe"
   }
   $found += Join-Path $env:ProgramFiles "LLVM\bin\clang-cl.exe"
   $clang = $found | Where-Object { Test-Path $_ } | Select-Object -First 1
   if (-not $clang) {
      throw "clang-cl not found. Add 'C++ Clang Compiler for Windows' in the Visual Studio Installer, or run: winget install LLVM.LLVM"
   }
   $bin = Split-Path $clang
   $env:PATH = "$bin;$env:PATH"
   if ($env:GITHUB_PATH) { Add-Content -Path $env:GITHUB_PATH -Value $bin -Encoding utf8 }
}

# metadata also fetches, so the checkout exists afterwards.
$metadata = cargo metadata --format-version 1 --locked --manifest-path (Join-Path $RepoRoot "Cargo.toml") | Out-String
if ($LASTEXITCODE -ne 0) { throw "cargo metadata failed" }
if ($metadata -notmatch '"manifest_path":"([^"]*sunhook-sys\\\\Cargo\.toml)"') {
   throw "sunhook-sys is not among the dependencies"
}
$crate = Split-Path ($Matches[1] -replace '\\\\', '\')

# sunhook-sys/shadowhook is a git symlink. Without core.symlinks Cargo writes
# it as a text file holding the target, and the C sources are not found. A
# junction does the same job without the privilege a symlink needs.
$link = Join-Path $crate "shadowhook"
if (Test-Path $link -PathType Leaf) {
   $target = [IO.Path]::GetFullPath((Join-Path $crate (Get-Content $link -Raw).Trim()))
   if (-not (Test-Path (Join-Path $target "src\main\cpp"))) { throw "ShadowHook's sources are not at $target" }
   Remove-Item $link
   New-Item -ItemType Junction -Path $link -Target $target | Out-Null
}
if (-not (Test-Path (Join-Path $link "src\main\cpp"))) { throw "ShadowHook's sources are not at $link" }

Write-Host "clang-cl: $((Get-Command clang-cl).Source)"
Write-Host "ShadowHook: $link"
