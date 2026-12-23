$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot\..
$oldPath = $env:Path
try {
    $env:Path = "$pwd\.tools\iverilog\bin;$env:Path;C:\iverilog\bin"
    .\.venv\Scripts\python.exe python/verify_results.py
    if ($LASTEXITCODE) { throw 'Regression failed' }
} finally {
    $env:Path = $oldPath
    Pop-Location
}
