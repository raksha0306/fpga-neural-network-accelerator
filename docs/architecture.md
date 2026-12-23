# Inference architecture

## What the experiment establishes

A useful accelerator must preserve a numerical specification across software and hardware. Two similar species make the decision less trivial than separating setosa. Four features and three hidden units keep every one of the 18 products traceable. The goal is reproducible integer inference with a visible completion signal.

```mermaid
flowchart LR
  A[Iris] --> B[Stratified split]
  B --> C[Fit scaler on train]
  C --> D[Train floating model]
  D --> E[Quantize and export]
  B --> F[Transform test rows]
  C --> F
  F --> E
  E --> G[Integer reference]
  E --> H[Verilog simulation]
  G --> I[Compare intermediates and outputs]
  H --> I
```

```text
IDLE --start--> HIDDEN --first_done--> OUTPUT_LAYER --last_done--> IDLE
                 |                         |                       done
4 bytes -> 3 rows of 4 MACs -> ReLU -> 3 bytes -> 2 rows of 3 MACs -> compare
```

Rows here mean groups of sequential operations. Each layer reuses a single MAC. Input features, weight buses, bias buses and shift must be stable through completion. Pulse start for one cycle while idle. A pulse during busy is ignored. A start held into idle requests another computation. Reset synchronously abandons work. Only read the final results when done is high.

## Follow the first sample

1. Keep original dataset labels 1 and 2. Subtract one to obtain versicolor 0 and virginica 1. Split into 40 training and 10 test flowers per class. Scaler statistics and scale calibration never use test examples.
2. Row 107 measures sepal length, sepal width, petal length and petal width in centimetres. Its values [7.3,2.9,6.3,1.8] become [1.50422,-0.05599,1.67038,0.22208] after subtracting each training mean and dividing by the corresponding training standard deviation.
3. The float model predicts class 1 from [-4.397745,2.833699]. Quantization packs [48,-2,53,7] as 0735fe30. The rightmost byte is feature zero.
4. First row running sums are -960, -944, 1759 and 2480. Bias raises the total to 5465. The other two sums with bias are -2331 and 3584. After ReLU and scaling the hidden bus holds 1c002b.
5. Two more dot products give [-4495,2903]. The high score wins, class 1. The first line of results/rtl.csv is 0,-4495,2903,1,35. The first zero means test position zero, not the dataset row number.

## Evidence and limitations

Python float, Python integer and RTL each scored 19/20. Row 70 was misclassified by all three. The integer reference and circuit agreed on all 24 vectors, including four additional patterns with no species labels. An exact implementation can reproduce a model error. The label score measures generalization, while integer agreement measures implementation correctness.

The hidden layer takes 21 edges, the handoff takes one, the final layer takes 12 and the controller recognizes completion one edge later. External loading and preprocessing are outside those 35 cycles. No board wrapper, clock closure or power measurements are included. Next compare a shared multiplier with parallel rows under identical device constraints.
