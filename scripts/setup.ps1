$ErrorActionPreference = 'Stop'
Push-Location $PSScriptRoot\..
try {
    if (!(Test-Path .venv\Scripts\python.exe)) {
        py -3.12 -m venv .venv
        if ($LASTEXITCODE) { throw 'Python 3.12 required' }
    }
    .\.venv\Scripts\python.exe -m pip install -r requirements.txt
    if ($LASTEXITCODE) { throw 'Dependency installation failed' }
} finally { Pop-Location }
