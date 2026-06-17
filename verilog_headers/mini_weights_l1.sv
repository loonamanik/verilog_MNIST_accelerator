// ============================================================
// mini_weights_l1.vh
// Minimal weight/bias constants for tb_layer1_datapath.
// 4 neurons x 8 inputs — all inputs within a neuron are equal.
//
//   neuron 0: weight=+10, bias=+5
//   neuron 1: weight=-10, bias=-5
//   neuron 2: weight=+20, bias= 0
//   neuron 3: weight= -5, bias=+10
// ============================================================

// FC1 weights — each row is one neuron, 8 inputs wide
localparam signed [7:0] FC1_W_0 [0:7] = '{8'sd10, 8'sd10, 8'sd10, 8'sd10, 8'sd10, 8'sd10, 8'sd10, 8'sd10};
localparam signed [7:0] FC1_W_1 [0:7] = '{-8'sd10,-8'sd10,-8'sd10,-8'sd10,-8'sd10,-8'sd10,-8'sd10,-8'sd10};
localparam signed [7:0] FC1_W_2 [0:7] = '{8'sd20, 8'sd20, 8'sd20, 8'sd20, 8'sd20, 8'sd20, 8'sd20, 8'sd20};
localparam signed [7:0] FC1_W_3 [0:7] = '{-8'sd5, -8'sd5, -8'sd5, -8'sd5, -8'sd5, -8'sd5, -8'sd5, -8'sd5};

// FC1 bias — one per neuron
localparam signed [7:0] FC1_B [0:3] = '{8'sd5, -8'sd5, 8'sd0, 8'sd10};
