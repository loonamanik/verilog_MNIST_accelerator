// ============================================================
// Module  : buffer
// Project : MLP Inference Accelerator
// Description:
//   Parameterized register array used as:
//     - hidden_buffer : DEPTH=64, WIDTH=16 (Layer 1 outputs)
//     - score_buffer  : DEPTH=10, WIDTH=16 (Layer 2 outputs)
//
//   Write : synchronous, on posedge clk when wr_en=1
//           data written to address wr_addr
//   Read  : combinational (asynchronous)
//           rd_addr is presented, rd_data appears instantly
//
//   This split (sync write / async read) is the standard
//   register-file style used in datapaths. It means the
//   FSM can read any entry without waiting a clock cycle.
//
// Ports:
//   clk     : clock
//   rst     : async reset — clears all entries to 0
//   wr_en   : write enable
//   wr_addr : write address (which neuron result to store)
//   wr_data : data to write (acc_out from MAC unit)
//   rd_addr : read address
//   rd_data : data at rd_addr (combinational)
// ============================================================

module buffer #(
    parameter DEPTH = 64,                       // 64 for hidden, 10 for score
    parameter WIDTH = 16
)(
    input  wire                         clk,
    input  wire                         rst,

    // ── Write port ────────────────────────────────────────
    input  wire                         wr_en,
    input  wire [$clog2(DEPTH)-1:0]    wr_addr,
    input  wire signed [WIDTH-1:0]     wr_data,

    // ── Read port ─────────────────────────────────────────
    input  wire [$clog2(DEPTH)-1:0]    rd_addr,
    output wire signed [WIDTH-1:0]     rd_data
);

    // ── Register array ────────────────────────────────────
    reg signed [WIDTH-1:0] mem [0:DEPTH-1];

    // ── Async read ────────────────────────────────────────
    assign rd_data = mem[rd_addr];

    // ── Sync write + reset ────────────────────────────────
    integer i;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (i = 0; i < DEPTH; i = i + 1)
                mem[i] <= {WIDTH{1'b0}};
        end else if (wr_en) begin
            mem[wr_addr] <= wr_data;
        end
    end

endmodule