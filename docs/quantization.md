# Fixed-point formats and rounding

## Give each stored integer a unit

Floating point stores a significand and an exponent so the spacing can vary. Fixed point uses a shared unit. Think of storing cents instead of dollars. Here the unit is 1/S where S is a positive multiplier. With S=32, code 48 represents 1.5. Signed INT8 means exactly eight bits, from -128 to 127.

For a group of real values v let P be the largest absolute magnitude. Choose S = 2^floor(log2(127/P)) for P greater than zero. log2 asks which power of two makes the ratio, floor rounds down and ^ means exponentiation here. Use S=1 for an all-zero group. The largest positive magnitude then fits. Calibrate features and hidden activations on training rows only. Each weight matrix has its own multiplier.

Define R(t) = sign(t) times floor(abs(t)+0.5). The sign is -1, 0 or 1 and abs removes the sign. R(-1.5) is -2. R(1.5) is 2. Define clip(t,L,U) as holding t between lower bound L and upper bound U. Quantization uses q = clip(R(v times S), -128, 127). Approximate the original by q/S. A code of 150 saturates at 127. Simply discarding upper bits could turn it negative.

## Units in this run

Value | Multiplier | Meaning of one count
---|---|---
Input x | 32 | 1/32
First weights w1 | 64 | 1/64
First bias and sum | 2048 | 1/2048
Hidden h | 16 | 1/16
Second weights w2 | 64 | 1/64
Final bias and logits | 1024 | 1/1024

A product multiplies both units. For input multiplier Sx and weight multiplier Sw, bias code B = R(b times Sx times Sw), where b is the learned real bias. B is signed 32-bit. Adding a bias scaled only by Sw would shrink its influence by Sx.

For neuron j let i count features. X_i and W_ji are their integer feature and weight codes. A_j = B_j + sum over i of X_i times W_ji. A is the accumulator result including bias. A single -128 times -128 gives 16384 and four such products give 65536. Signed 16 bits cannot hold this sum. The exporter checks absolute bias plus 65536 stays below 2^31, protecting every partial sum. The standalone MAC would wrap on unbounded repeated accumulation.

## Trace the conversion

For row 107, (7.3 - 6.3325)/0.64319029 gives 1.50422. Multiplying by 32 and rounding gives 48. First weight -0.3136256 times 64 rounds to -20. First bias 1.45737 times 2048 rounds to 2985. [Dense layer arithmetic](hardware_design.md) gives A_0 = 5465.

ReLU computes P_j = max(0,A_j). The new integer unit is coarser. Divide by D = Sx times Sw divided by Sh, where Sh is the hidden multiplier. Here D=128=2^7. The shift count k is log2(D). Compute H_j = min(127, floor((P_j + floor(D/2))/D)). Adding the half step before the shift rounds a tie upward. After ReLU all inputs to this step are nonnegative.

```text
5465 + 64 = 5529       5529 >> 7 = 43
   64 + 64 = 128        128 >> 7 = 1
   63 + 64 = 127        127 >> 7 = 0
```

The Verilog scaler widens before addition. At shift zero the half step is zero. Unsupported shifts stop export. The final layer uses signed sums directly. Argmax means the index with the greatest score. Strictly greater selects class 1, so equality returns class 0.

Quantization changes score magnitudes. -4495/1024 is approximately -4.390 while the float logit was -4.398. None of the twenty winning classes changed.
