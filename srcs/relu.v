// ============================================================
// Module : relu
// Project : MLP Inference Accelerator
// Description : Rectified Linear Unit (ReLU) activation
//               If input is negative  → output 0
//               If input is positive  → output input unchanged
//
// Data format : Signed fixed-point, Q1.7 (8 fractional bits)
//               MSB is the sign bit in two's complement
// ============================================================
 
module relu #(
    parameter WIDTH = 16        // must match MAC accumulator output width
)(
    input  wire signed [WIDTH-1:0] data_in,   // from MAC accumulator
    output wire signed [WIDTH-1:0] data_out   // to hidden_buffer or score_buffer
);
 
    // If the sign bit (MSB) is 1 → number is negative → output 0
    // If the sign bit (MSB) is 0 → number is positive → pass through
    assign data_out = (data_in[WIDTH-1] == 1'b1) ? {WIDTH{1'b0}} : data_in;
 
endmodule