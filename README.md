# FPGA-oriented INT8 neural network inference accelerator

A small PyTorch classifier implemented as a clocked Verilog circuit and verified with Icarus Verilog. The design makes every multiply, rounding step and control transition observable in simulation.

[Architecture](docs/architecture.md) | [Hardware design](docs/hardware_design.md) | [Implementation](docs/implementation.md) | [Setup](docs/setup.md)

## Measured simulation results

| Measurement | Result |
|---|---|
| Float training | 78/80 (97.5%) |
| Float test | 19/20 (95%) |
| Python INT8 test | 19/20 (95%) |
| Verilog test | 19/20 (95%) |
| Changed predictions after quantization | 0 |
| MAC / ReLU and scaling / neuron | 9 / 8 / 3 passed |
| Dense layer / full network | 24 / 24 passed respectively |
| Total directed cases | 68 passed, 0 failed |
| RTL vs integer mismatches | 0 |
| Hidden layer / full network latency | 21 / 35 clock cycles |

All three classifiers missed Iris row 70. Each layer-level and network-level suite uses the same 20 held-out rows and four synthetic vectors. The synthetic vectors exercise zero, minimum, maximum and alternating extreme inputs. Only labeled rows contribute to accuracy.

[Summary](results/summary.json) and [RTL output](results/rtl.csv) record the successful run. CSV columns are vector index, signed score 0, signed score 1, predicted class and cycles.

The hidden layer takes 3 x 7 cycles. One handoff cycle, 2 x 6 output cycles and one completion cycle bring the total to 35.

## Architecture

```mermaid
flowchart LR
    X[4 signed INT8 inputs] --> H[Hidden MAC and bias]
    H --> R[ReLU and rounded shift]
    R --> A[3 activation bytes]
    A --> O[Output MAC and bias]
    O --> L[2 signed INT32 logits]
    L --> C[Signed comparison]
    F[Controller] -. start .-> H
    F -. handoff .-> O
    O -. done .-> F
```

Versicolor and virginica provide a binary task small enough to trace every product. Training uses scikit-learn preprocessing fitted on training rows, PyTorch Adam and cross-entropy. NumPy supplies an independent integer reference. Each layer reuses one signed 8-bit multiplier with a 32-bit accumulator. The controller sequences the two layers.

Input and weight multipliers are 32 and 64. First-layer biases use 2048. Hidden outputs are rounded by adding 64 before shifting right seven bits and saturating at 127. Output biases use 1024. Signed logits stay at full width. See [quantization](docs/quantization.md).

Hold the feature and parameter buses stable. Pulse start for one edge when busy is low. Read the result on done. Synchronous active-high reset aborts a transaction.

## MAC trace

![Signed MAC inputs, product and accumulator in GTKWave](docs/mac.png)

At 25 ns the accumulator falls from 12 to 2 after adding -10. At 45 ns the product is 81, but enable is low so the accumulator holds 2.

## Windows quick start

Use 64-bit Python 3.12 and the [Icarus Windows bundle](https://bleyer.org/icarus/) including GTKWave. In PowerShell at the project root run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/setup.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/run_all.ps1
Get-Content results/summary.json
```

With exported vectors present, rerun simulation and inspect traces:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/run_simulation.ps1
$env:Path = "$PWD\.tools\iverilog\bin;$env:Path;C:\iverilog\bin"
gtkwave waveforms/mac.vcd docs/mac.gtkw
```

[Waveform walkthrough](docs/simulation.md) covers signal selection and individual compilation.

## Repository map

- **python/** trains, quantizes, computes exact expectations and compares RTL results.
- **rtl/** and **testbench/** contain design sources and five self-checking benches.
- **models/** and **weights/** hold the checkpoint, preprocessing arrays, numerical scales and packed hex vectors.
- **scripts/** runs the Windows workflow. **results/** contains the latest recorded measurements.
- **docs/** contains design notes, arithmetic examples, setup instructions and a GTKWave layout.
- **build/** and **waveforms/** are regenerated and excluded from Git.

## Limits and next experiments

The simulator measures cycles from accepted start to done. Preprocessing and parameter delivery are external. The sample size is small. No synthesis, FPGA deployment, physical clock rate or speedup was measured. Next compare parallel rows and shared arithmetic under identical device and timing constraints.
