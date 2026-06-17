// ============================================================
// Module  : mac_unit
// Project : MLP Inference Accelerator
// Description:
//   Signed Multiply-Accumulate unit.
//   Each clock cycle (when en=1):
//       accumulator += (data_in × weight)
//
//   clr resets accumulator — assert for one cycle before
//   starting each new neuron.
//
//   valid pulses high for one cycle after MAX_COUNT cycles,
//   signalling the FSM that this neuron's dot product is done.
//
// Bit widths:
//   data_in / weight : signed  8-bit  (Q1.7 fixed point)
//   product          : signed 16-bit  (8+8)
//   accumulator      : signed 26-bit  (enough for 784x127x127)
//   acc_out          : signed 16-bit  (acc >> ACC_SHIFT)
// ============================================================

module mac_unit #(
    parameter IN_WIDTH  = 8,
    parameter ACC_WIDTH = 26,
    parameter OUT_WIDTH = 16,
    parameter MAX_COUNT = 783,
    parameter SHIFT_VAL = 10
)(
    input  wire                        clk,
    input  wire                        rst,
    input  wire                        clr,
    input  wire                        en,
    input  wire signed [IN_WIDTH-1:0]  data_in,
    input  wire signed [IN_WIDTH-1:0]  weight,
    input  wire signed [IN_WIDTH-1:0]  bias,      
    output reg  signed [OUT_WIDTH-1:0] acc_out,
    output reg                         valid
);
    localparam ACC_SHIFT = ACC_WIDTH - OUT_WIDTH; 

    reg  signed [ACC_WIDTH-1:0]        accumulator;
    wire signed [(IN_WIDTH*2)-1:0]     product;
    reg  [$clog2(MAX_COUNT+1)-1:0]     count;

    assign product = data_in * weight;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            accumulator <= {ACC_WIDTH{1'b0}};
            acc_out     <= {OUT_WIDTH{1'b0}};
            count       <= 0;
            valid       <= 1'b0;
        end else if (clr) begin
            accumulator <= {ACC_WIDTH{1'b0}};
            count       <= 0;
            valid       <= 1'b0;
        end else if (en) begin
            if (count == MAX_COUNT - 1) begin
                // Verilog automatically sign-extends 'product' and 'bias' 
                // to ACC_WIDTH because 'accumulator' is ACC_WIDTH.
                // $signed() guarantees the shift arithmetic is preserved.
                acc_out     <= $signed(accumulator + product + bias) >>> SHIFT_VAL;
                accumulator <= {ACC_WIDTH{1'b0}};
                count       <= 0;
                valid       <= 1'b1;
            end else begin
                // Implicitly sign-extends 'product' to match 'accumulator'
                accumulator <= accumulator + product;
                count       <= count + 1;
                valid       <= 1'b0;
            end
        end else begin
            valid <= 1'b0;
        end
    end

endmodule