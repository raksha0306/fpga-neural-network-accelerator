# Implementation notes

Read in execution order. Open each named file alongside this guide. Statements are identified by their code so edits that move a line do not break the guide.

## scripts and data contracts

setup.ps1 chooses Python 3.12 and installs pinned direct dependencies into .venv. Push-Location makes relative file paths start at the repository root. finally restores the old location even after an exception. run_all.ps1 creates output directories then runs the three Python stages in order. Checking LASTEXITCODE prevents training errors from being hidden by stale exports. run_simulation.ps1 adds local tools to this process only, invokes verify_results.py and restores PATH.

The float state dictionary lives in models/iris.pt. models/data.npz stores preprocessing, float parameters, inputs, labels and scores. weights/integer.npz carries quantized arrays to Python. Hexadecimal .mem files carry the same integers to the simulator. Each parameter file contains one packed word. Sample files contain one line per vector. Signed bytes occupy two hex digits and signed sums occupy eight. The first logical element occupies the least significant bits. The expected files enter only the testbench comparison logic.

## train_model.py

- Imports give access to arrays, tensor layers, data, splitting and scaling. train() groups the work. The __main__ guard prevents retraining when the module is imported.
- manual_seed fixes initialization. set_num_threads(1) limits CPU workers on this tiny workload. load_iris supplies feature and target arrays. flatnonzero returns original row IDs for the two selected species. That preserves the ability to find a wrong example later.
- train_test_split returns two index arrays. stratify keeps the class balance. random_state fixes the example order. Without it two runs could test different flowers.
- fit(iris.data[train_ids]) learns four means and standard deviations. transform applies those same values everywhere. Only selected indices reach the loss. Fitting on all rows leaks information.
- float32 matches Linear parameters. long supplies integer targets. Subtracting 1 maps original indices into the two score positions. Passing label 2 to a two-score loss would be out of bounds.
- Sequential creates the layers. Without ReLU the two affine equations could collapse into a single affine transformation. Adam receives model.parameters() so it can update both layers.
- Each iteration clears gradients, evaluates training rows, differentiates and steps. Removing step leaves random weights. Removing zero_grad mixes old and new gradients.
- eval and no_grad prepare inference. argmax(1) searches across scores in each row. axis 0 would compare different flowers. sum counts matches. torch.save preserves learned tensors while savez records the arrays needed outside PyTorch. Index 2 refers to the second Linear because ReLU occupies index 1.

## quantize_weights.py

- scale takes the maximum absolute value so large negative weights count too. The zero special case avoids division by zero. floor of the base-two logarithm chooses the largest fitting power of two.
- quantize widens to float64 before applying the multiplier. sign and floor implement symmetric tie handling. NumPy round would use even ties. isfinite rejects NaN and infinity. Bias has a separate bound check because clipping it to INT8 changes the equation.
- write_mem uses atleast_2d so even one vector has a row. The mask (1 shifted left by bits) minus one keeps the low bits. For -2 it emits fe. Fixed width prevents zero fields from disappearing. Reversing fields places index zero at the right.
- export recomputes float hidden values from train and transposed weights. Omitting .T breaks the matrix shapes. map assigns independent scales. log2 of the ratio gives the shift. A negative value would need a left shift, so export stops.
- The loop pairs each parameter with its multiplier. ravel puts every neuron row consecutively. vstack appends four stress inputs below the test rows. Changing that count requires updating the testbench memories and loop bounds.

## reference_model.py and verify_results.py

- infer computes all rows with matrix operations independent of the RTL schedule. Adding b1 broadcasts across vectors. 1 shifted by shift gives the divisor. maximum implements ReLU. Adding divisor//2 before // matches round-to-nearest. clip prevents wrap. logits bypass ReLU. argmax returns the first maximum.
- The rounding assertion checks both signs. classes[:,None] adds a column so each class occupies its own line. The files sums, hidden, logits and classes are comparison data only.
- simulate compiles each named top with all design sources. A missing compiler raises an exception. check=True stops on compile errors. Capturing stdout allows printing a failing simulation before check_returncode stops execution. Requiring PASS prevents an early finish from counting as success.
- compare loads the comma-separated file. column_stack assembles expected position, two logits and winner. assert_array_equal checks every field and all latencies. The first len(y) rows alone count toward accuracy. Original row IDs identify mistakes. summary.json describes the last successful run. After any failure resolve it and rerun before relying on saved reports.

## rtl/mac.v and rtl/relu.v

- The timescale sets a nanosecond delay unit with picosecond precision. The module ports define wires and storage width. signed [7:0] makes fe mean -2. The 16-bit product preserves -128 times -128. A shorter wire could silently truncate it.
- {{16{product[15]}},product} repeats the sign bit sixteen times and concatenates the original value. This is wiring. The adder therefore receives a 32-bit two's complement value.
- always @(posedge clk) describes edge-triggered storage. The reset branch clears all accumulator bits. else if gives reset priority. Missing the enable condition would count idle inputs. Nonblocking assignment makes all registers sample the old state together.
- x[31] controls a zero-or-input multiplexer. The second module requant uses a zero-shift branch to avoid an invalid shift count. The leading zero widens the addition. The variable right shift selects the new unit. Testing rounded before slicing preserves saturation.

## rtl/neuron.v

- Parameter N is 4 or 3. Each operand bus is N bytes. index is a three-bit register that must also represent the finishing count N.
- [index*8 +: 8] selects eight consecutive bits starting at index times eight. This describes a multiplexer. The signed intermediate wires restore the intended interpretation.
- accept combines request and readiness. reset OR accept clears the local accumulator before a new dot product. busy AND index less than N permits exactly N products. At index N the unused selection can be unknown but the MAC is disabled.
- done defaults low on each edge. Reset clears stored outputs. Acceptance starts at index zero. The increment schedules the next pair. At index N the accumulator already includes the final pair, so value captures acc plus bias and done rises. Capturing at N-1 would omit one product.

## rtl/dense_layer.v and rtl/neural_network.v

- M counts neurons. row selects one N-byte weight row and a 32-bit bias. launch starts the reused engine for one edge. The busy outputs from inner modules are available for observation. complete controls when the result is safe.
- activation and scaler run continuously. At complete, indexed nonblocking writes store a raw sum and a byte in their respective lanes. Without indexed writes a later neuron could overwrite earlier results.
- At M-1 the layer releases busy and pulses done. Otherwise it increments row and raises launch for the next edge, allowing new operands to settle.
- localparam assigns names to the three controller states. busy follows state continuously. first accepts start only when idle. first_done starts last. hidden is already registered by that handoff. The second instance consumes three bytes per row and keeps raw logits. Its scaled port is unused.
- The two $signed casts are essential because slices are unsigned by default. A negative logit would otherwise resemble a large positive number. The state case waits for the right completion event. The default branch returns to idle for an invalid state. Reset both layers and controller to avoid a delayed obsolete result.

## Five testbenches

- mac_tb drives operands, waits for a rising edge and delays one unit to inspect the updated register. Its nine calls include a held value and reset priority.
- relu_tb allows combinational logic to settle for one unit. Each call checks both rectification and scaling including a half step.
- neuron_tb drives on falling edges, waits for done and checks value and busy. A separate timeout catches deadlock. The second pattern multiplies four pairs of -128.
- dense_layer_tb loads inputs and expected arrays using $readmemh. It aborts an inference with reset, then issues a request during busy on every vector. The while loop counts completed periods. Reduction XOR becomes unknown for an unknown bit, which triggers failure. Case inequality compares every packed lane.
- neural_network_tb adds second-layer memories, score and class checks. $fopen obtains a file handle. $fdisplay writes signed decimal values. $fclose flushes them. $fatal ends a mismatch with a failing exit status. The success message comes after all comparisons. Both benches require done to fall on the next cycle.

Removing reversed(words) changes the packed lane order. The first selected feature changes, weight rows also move, and the independent Python arrays retain their order. Inspect the first neuron before blaming argmax.
