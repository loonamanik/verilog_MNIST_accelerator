

module layer2_datapath #(
    parameter IN_WIDTH  = 8,
    parameter ACC_WIDTH = 26,
    parameter OUT_WIDTH = 16,
    parameter N_NEURONS = 10,
    parameter N_HIDDEN  = 64
)(
    input  wire                                clk,
    input  wire                                rst,
    input  wire                                en,
    input  wire                                start_neuron,
    input  wire signed [OUT_WIDTH-1:0]         hidden_in,
    output wire [(OUT_WIDTH*N_NEURONS)-1:0]    score_bus,
    output wire [5:0]         hidden_cnt_out, // Parameterized output width
    output wire                                layer2_done
);
    `include "weights.vh"
    // ── Dynamic Width Declarations ────────────────────────
    localparam HIDDEN_BIT_WIDTH = $clog2(N_HIDDEN);
    localparam NEURON_BIT_WIDTH = $clog2(N_NEURONS);

    wire [HIDDEN_BIT_WIDTH-1:0] hidden_cnt;
    wire [NEURON_BIT_WIDTH-1:0] neuron_cnt;
    wire                        hidden_at_max;
    wire                        neuron_at_max;
    wire signed [OUT_WIDTH-1:0] acc_out;
    wire                        mac_valid;

    // ── Hidden counter (inner: 0→63) ──────────────────────
    counter #(.MAX_VAL(N_HIDDEN-1)) hidden_counter (
        .clk(clk), .rst(rst), .clr(start_neuron),
        .en(en), .count(hidden_cnt), .at_max(hidden_at_max)
    );

    // ── Neuron counter (outer: 0→9) ───────────────────────
    counter #(.MAX_VAL(N_NEURONS-1)) neuron_counter (
        .clk(clk), .rst(rst), .clr(start_neuron),
        .en((hidden_cnt == N_HIDDEN - 1)&& en), .count(neuron_cnt), 
        .at_max(neuron_at_max)
    );

    // ── Combined weight + bias lookup ─────────────────────
    reg signed [IN_WIDTH-1:0] weight_reg;
    reg signed [IN_WIDTH-1:0] bias_reg;

    always @(*) begin
        case (neuron_cnt)
            4'd0: begin weight_reg = FC2_W_0[hidden_cnt]; bias_reg = FC2_B[0]; end
            4'd1: begin weight_reg = FC2_W_1[hidden_cnt]; bias_reg = FC2_B[1]; end
            4'd2: begin weight_reg = FC2_W_2[hidden_cnt]; bias_reg = FC2_B[2]; end
            4'd3: begin weight_reg = FC2_W_3[hidden_cnt]; bias_reg = FC2_B[3]; end
            4'd4: begin weight_reg = FC2_W_4[hidden_cnt]; bias_reg = FC2_B[4]; end
            4'd5: begin weight_reg = FC2_W_5[hidden_cnt]; bias_reg = FC2_B[5]; end
            4'd6: begin weight_reg = FC2_W_6[hidden_cnt]; bias_reg = FC2_B[6]; end
            4'd7: begin weight_reg = FC2_W_7[hidden_cnt]; bias_reg = FC2_B[7]; end
            4'd8: begin weight_reg = FC2_W_8[hidden_cnt]; bias_reg = FC2_B[8]; end
            4'd9: begin weight_reg = FC2_W_9[hidden_cnt]; bias_reg = FC2_B[9]; end
            default: begin weight_reg = {IN_WIDTH{1'b0}}; bias_reg = {IN_WIDTH{1'b0}}; end
        endcase
    end

    // ── MAC unit ──────────────────────────────────────────
    mac_unit #(
        .IN_WIDTH(IN_WIDTH), .ACC_WIDTH(ACC_WIDTH),
        .OUT_WIDTH(OUT_WIDTH), .MAX_COUNT(N_HIDDEN),
        .SHIFT_VAL(0)
    ) mac (
        .clk(clk), .rst(rst), .clr(start_neuron), .en(en),
        .data_in(hidden_in), .weight(weight_reg),
        .bias(bias_reg), 
        .acc_out(acc_out), .valid(mac_valid)
    );

    // ── Dedicated Writeback Tracking Address ──────────────
    reg [NEURON_BIT_WIDTH-1:0] neuron_write_addr;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            neuron_write_addr <= {NEURON_BIT_WIDTH{1'b0}};
        end else if (start_neuron) begin
            neuron_write_addr <= {NEURON_BIT_WIDTH{1'b0}};
        end else if (mac_valid) begin
            neuron_write_addr <= neuron_write_addr + 1'b1;
        end
    end

    // ── Score registers + packed bus ──────────────────────
    reg signed [OUT_WIDTH-1:0] scores [0:N_NEURONS-1];
    integer k;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            for (k = 0; k < N_NEURONS; k = k + 1)
                scores[k] <= {OUT_WIDTH{1'b0}};
        end else if (mac_valid) begin
            scores[neuron_write_addr] <= acc_out; 
        end
    end

    genvar g;
    generate
        for (g = 0; g < N_NEURONS; g = g + 1) begin : pack
            assign score_bus[(g*OUT_WIDTH) +: OUT_WIDTH] = scores[g];
        end
    endgenerate

    assign hidden_cnt_out = hidden_cnt;
    assign layer2_done    = mac_valid && (neuron_write_addr == N_NEURONS-1);

endmodule