$ErrorActionPreference = "Stop"

$tokens = $null
$parseErrors = $null
[void][System.Management.Automation.Language.Parser]::ParseFile(
    (Join-Path $PSScriptRoot "WinMac.ps1"),
    [ref]$tokens,
    [ref]$parseErrors
)
if ($parseErrors.Count -gt 0) {
    throw ($parseErrors | ForEach-Object { $_.Message } | Out-String)
}

$compiler = Join-Path $env:WINDIR "Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if (-not (Test-Path -LiteralPath $compiler)) {
    throw "The .NET Framework C# compiler was not found on this Windows runner."
}

$outputDirectory = Join-Path $PSScriptRoot "dist"
New-Item -ItemType Directory -Path $outputDirectory -Force | Out-Null
$outputPath = Join-Path $outputDirectory "WinMac-v1.1.exe"

& $compiler `
    /nologo `
    /target:winexe `
    /platform:anycpu `
    /reference:System.Windows.Forms.dll `
    /resource:"$PSScriptRoot\WinMac.ps1,WinMac.ps1" `
    "/out:$outputPath" `
    "$PSScriptRoot\WinMacAssemblyInfo.cs" `
    "$PSScriptRoot\WinMacLauncher.cs"

if ($LASTEXITCODE -ne 0) {
    throw "Compiling WinMac-v1.1.exe failed with exit code $LASTEXITCODE."
}

Write-Host "Created $outputPath"
