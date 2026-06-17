// ============================================================
// Module  : counter
// Project : MLP Inference Accelerator
// Description:
//   Parameterized up-counter with synchronous clear and
//   rollover (at_max) signal.
//
//   Instantiated twice per layer:
//     - neuron_counter : MAX_VAL = 63  (Layer 1) or 9  (Layer 2)
//     - pixel_counter  : MAX_VAL = 783 (Layer 1) or 63 (Layer 2)
//
//   at_max goes high for ONE cycle when count == MAX_VAL.
//   On that same cycle the counter resets to 0 automatically.
//
// Ports:
//   clk    : clock
//   rst    : async reset → count = 0
//   clr    : sync  clear → count = 0 (use to restart counting)
//   en     : count enable (count only when en=1)
//   count  : current count value
//   at_max : high for one cycle when count reaches MAX_VAL
// ============================================================

module counter #(
    parameter MAX_VAL = 783                         // override per instance
)(
    input  wire                             clk,
    input  wire                             rst,
    input  wire                             clr,
    input  wire                             en,
    output reg  [$clog2(MAX_VAL+1)-1:0]    count,
    output reg                              at_max
);

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            count  <= 0;
            at_max <= 1'b0;

        end else if (clr) begin
            count  <= 0;
            at_max <= 1'b0;

        end else if (en) begin
            if (count == MAX_VAL) begin
                count  <= 0;        // auto-rollover
                at_max <= 1'b1;     // pulse for this cycle
            end else begin
                count  <= count + 1;
                at_max <= 1'b0;
            end
        end else begin
            at_max <= 1'b0;
        end
    end

endmodule