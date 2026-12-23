# Windows setup

## Open the correct folder

From PowerShell, clone the repository once. If already cloned, open the project root in VS Code and start at Get-Location.

```powershell
git clone https://github.com/raksha0306/fpga-neural-network-accelerator.git
Set-Location fpga-neural-network-accelerator
Get-Location
py -0p
py -3.12 --version
py -3.12 -m pip --version
git --version
```

Tested with 64-bit Python 3.12.3. If needed use the [Python Windows downloads](https://www.python.org/downloads/windows/) and select a Python 3.12 x64 installer with pip and the launcher. [Git for Windows](https://git-scm.com/download/win) provides git. Restart the terminal after installation.

## Python packages

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/setup.ps1
.\.venv\Scripts\python.exe -m pip check
.\.venv\Scripts\python.exe -c "import torch,numpy,sklearn; print(torch.__version__, torch.version.cuda)"
```

The expected PyTorch build is 2.7.1+cpu. CUDA should print None. The policy option applies to this new process only. Review scripts before running. In VS Code use Ctrl+Shift+P > Python: Select Interpreter and choose .venv\Scripts\python.exe if the Python extension is installed.

Manual equivalent for a fresh checkout:

```powershell
py -3.12 -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
deactivate
```

If activation is blocked, skip activation and use .\.venv\Scripts\python.exe in place of python. The scripts already do this.

## Compiler and viewer

The simulation script also supports local binaries under .tools/iverilog/bin. That directory is ignored by Git. On a fresh machine use the [Icarus Windows package with GTKWave](https://bleyer.org/icarus/). Download iverilog-v14-20260804-x64_setup.exe, open it, select Icarus and GTKWave, choose C:\iverilog if writable, click Install and Finish. If access is denied use a user-writable directory and put its bin folder first in the session path. If the installer requests elevation and you lack permission ask your administrator to install the bundle.

```powershell
$env:Path = "$PWD\.tools\iverilog\bin;$env:Path;C:\iverilog\bin"
Get-Command iverilog,vvp,gtkwave
iverilog -V
vvp -V
gtkwave --version
```

This PATH lasts for the terminal session. For a permanent user setting if desired, search Windows for Edit environment variables for your account, edit user Path, choose New, add the installed bin folder and reopen VS Code. Avoid replacing existing entries.

## Run

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/run_all.ps1
Get-Content results/summary.json
gtkwave waveforms/mac.vcd
```

For individual stages run in order:

```powershell
.\.venv\Scripts\python.exe python/train_model.py
.\.venv\Scripts\python.exe python/quantize_weights.py
.\.venv\Scripts\python.exe python/reference_model.py
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/run_simulation.ps1
```

[Simulation](simulation.md) gives the individual compiler and runtime commands. If pip cannot find a wheel check the 64-bit interpreter and internet access to PyPI and download.pytorch.org. If a file cannot be opened check Get-Location, close viewers locking files and confirm OneDrive has downloaded the folder locally. A missing .mem file requires running all stages. If iverilog works but vvp fails, check that both resolve to the same distribution. Vivado is optional and is not installed by setup.
