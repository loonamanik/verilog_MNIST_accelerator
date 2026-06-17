// ============================================================
// Module : argmax
// Project : MLP Inference Accelerator
// Description : Finds the index of the largest value among
//               10 signed scores (one per digit class 0-9).
//               The index IS the predicted digit.
//
//               Vivado-compatible version:
//               Scores are packed into one wide input bus
//               [16*10-1 : 0] = 160 bits total.
//               Internally unpacked into 10 x 16-bit values.
//
// Port layout (score bus, LSB to MSB):
//   bits [15:0]   → score[0]   (digit 0)
//   bits [31:16]  → score[1]   (digit 1)
//   ...
//   bits [159:144] → score[9]  (digit 9)
// ============================================================

module argmax #(
    parameter NUM_CLASSES = 10,
    parameter WIDTH       = 16
)(
    input  wire [(WIDTH*NUM_CLASSES)-1:0] score_bus,   // 160-bit packed input
    output reg  [3:0]                     prediction   // predicted digit 0-9
);

    // ── Unpack bus into individual signed scores ─────────────
    wire signed [WIDTH-1:0] score [0:NUM_CLASSES-1];

    genvar g;
    generate
        for (g = 0; g < NUM_CLASSES; g = g + 1) begin : unpack
            assign score[g] = score_bus[(g*WIDTH) +: WIDTH];
        end
    endgenerate

    // ── Combinational argmax search ──────────────────────────
    reg signed [WIDTH-1:0] max_val;
    integer i;

    always @(*) begin
        max_val    = score[0];
        prediction = 4'd0;

        for (i = 1; i < NUM_CLASSES; i = i + 1) begin
            if (score[i] > max_val) begin
                max_val    = score[i];
                prediction = i[3:0];
            end
        end
    end

endmodule