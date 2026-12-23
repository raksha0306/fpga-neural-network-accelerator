$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot\..
try {
    foreach ($dir in 'models','weights','results') {
        New-Item -Force -ItemType Directory $dir | Out-Null
    }
    foreach ($stage in 'train_model','quantize_weights','reference_model') {
        .\.venv\Scripts\python.exe "python/$stage.py"
        if ($LASTEXITCODE) { throw "$stage failed" }
    }
    & .\scripts\run_simulation.ps1
} finally { Pop-Location }
