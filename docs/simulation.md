# Simulation and waveform analysis

A simulator evaluates a circuit description as signals change in virtual time. A testbench supplies the clock, reset, stimuli and expected answers. Icarus compiles and elaborates the selected top. Its vvp runtime executes the resulting program. From the project root in PowerShell:

```powershell
$env:Path = "$PWD\.tools\iverilog\bin;$env:Path;C:\iverilog\bin"
New-Item -ItemType Directory -Force build,waveforms | Out-Null
iverilog -g2012 -Wall -s mac_tb -o build/mac.vvp rtl/mac.v testbench/mac_tb.v
vvp build/mac.vvp
gtkwave waveforms/mac.vcd
```

A Value Change Dump (VCD) records signal declarations, times and changes. $dumpfile names it and $dumpvars chooses the scope. Expand mac_tb then dut in GTKWave, select clk, reset, enable, a, b, product and acc and click Append. Use Zoom Fit and set numerical buses to signed decimal. A 1 ps file unit means 5000 ticks equal 5 ns.

Time in ns | acc after rising edge | Reason
---|---|---
5 | 0 | reset wins
15 | 12 | 3 times 4
25 | 2 | add -10
35 | 2 | zero
45 | 2 | enable low
55 | 16386 | add 16384
65 | 130 | add -16256
75 | 16259 | add 16129
85 | 0 | reset

## Trace inference

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/run_simulation.ps1
gtkwave waveforms/neural_network.vcd
```

Append clk, reset, start, busy, done, dut.state, dut.first.row, dut.first.engine.index, dut.first.engine.acc, dut.first_done, actual_hidden, dut.last_done, actual and prediction. Packed words are easier to read in hex. Split scores into low and high 32-bit lanes for signed conversion.

The opening transaction is deliberately reset. Choose the next rising edge with start high and busy previously low. That is edge zero. Ignore the extra busy-time start. Place another marker on the edge that raises done. There are 35 full periods between markers. The testbench samples on falling edges after register updates. The first complete request is accepted at 65 ns and finishes at 415 ns. A 350 ns simulated interval follows from the artificial clock. It is not an FPGA speed measurement.

Each hidden row needs launch, four products, bias capture and row storage. Three rows take 21 periods. Add one handoff, two rows of six and one final recognition edge. The VCD files for neuron, relu and dense_layer isolate smaller parts.

## When a check fails

Read the first FATAL line and sample index. Recompile after edits. X means unknown, often missing reset or a failed file load. For a wrong sign inspect product in signed decimal. For a wrong last term inspect index and acc. If sums agree but bytes differ, check shift and half_step. If scores agree but class differs, inspect signed comparison. A timeout suggests a missing pulse.

A deliberate change of expected 12 to 13 in a temporary MAC test produced acc=12 expected=13 and exit code 1. Restore the correct test and run the regression again. Driving stimuli on falling edges separates input changes from rising-edge sampling.
