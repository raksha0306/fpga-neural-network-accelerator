# Dense layer arithmetic

## From one neuron to a layer

A neuron is a weighted vote plus a starting offset. Features are measurements, weights describe their influence and bias moves the decision boundary. For features [2,3], weights [4,-1] and bias 5, multiply matching entries and sum to get 8-3=5. This dot product plus bias gives 10. ReLU keeps 10. A value of -10 would become 0.

A dense layer connects every input to every neuron. Stack weight rows to form a matrix. Matrix multiplication computes many dot products at once in mathematical notation. The hardware can schedule them one product at a time. Training finds weights and inference reuses them.

## Complete integer example

Use the first row of weights/inputs.mem. Read bytes from the right, interpreting FE as -2. The four features are [48,-2,53,7]. Each parenthesis below is one product. The extra term is the bias.

Neuron | Calculation | Result
---|---|---
H0 | (-960)+(16)+(2703)+(721)+2985 | 5465
H1 | (672)+(-28)+(-4876)+(-560)+2461 | -2331
H2 | (1776)+(74)+(2173)+(14)-453 | 3584

After ReLU divide by 128 and round to nearest, giving [43,0,28]. [Quantization](quantization.md) explains the divisor. Now compute both outputs.

- Class 0 gets 43 times -77 plus 0 times 99 plus 28 times -29 minus 372 = -4495.
- Class 1 gets 43 times 55 plus 0 times -61 plus 28 times 17 plus 62 = 2903.

The larger score belongs to virginica. Raw signed logits preserve evidence even when both scores are negative. In Verilog, one enabled edge of acc <= acc + extended_product supplies one term. The neuron captures acc + bias after the final term.

## Where the work grows

An artificial neural network (ANN) with 1024 inputs and 1024 dense outputs needs 1,048,576 products per example. A convolutional neural network (CNN) repeats a dot product with a small window at many image positions. A recurrent neural network (RNN) combines input and prior state at each time step. Transformers use matrix products for attention scores and learned projections. Each needs frequent access to parameters and activations.

FPGA logic can stream values through DSP blocks, hold frequently reused data locally and compute several products per edge. More lanes need more memory ports or wider words. Each layer reuses one MAC across rows. Parallel rows would require simultaneous weight reads and additional multipliers.
