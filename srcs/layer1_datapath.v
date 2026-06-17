

module layer1_datapath #(
    parameter IN_WIDTH  = 8,
    parameter ACC_WIDTH = 26,
    parameter OUT_WIDTH = 16,
    parameter N_NEURONS = 64,
    parameter N_INPUTS  = 784
)(
    input  wire                         clk,
    input  wire                         rst,
    input  wire                         en,
    input  wire                         start_neuron,
    input  wire signed [IN_WIDTH-1:0]   pixel_in,
    // FIX 1: Dynamic width for rd_addr to match the buffer depth parameter
    input  wire [$clog2(N_NEURONS)-1:0] rd_addr, 
    output wire signed [OUT_WIDTH-1:0]  hidden_out,
    output wire                         layer1_done
);
    `include "weights.vh"
    // FIX 2: Dynamic width tracking instead of hardcoded [9:0] and [5:0]
    wire [$clog2(N_INPUTS)-1:0]  pixel_cnt;
    wire [$clog2(N_NEURONS)-1:0] neuron_cnt;
    
    wire                         pixel_at_max;
    wire                         neuron_at_max;
    wire signed [OUT_WIDTH-1:0]  acc_out;
    wire                         mac_valid;

    counter #(.MAX_VAL(N_INPUTS-1)) pixel_counter (
        .clk(clk), .rst(rst), .clr(start_neuron),
        .en(en), .count(pixel_cnt), .at_max(pixel_at_max)
    );

    // ── Delay pixel_at_max by one cycle ───────────────────
    reg pixel_at_max_d;
    always @(posedge clk or posedge rst) begin
        if (rst) pixel_at_max_d <= 1'b0;
        else     pixel_at_max_d <= pixel_at_max;
    end
    
    counter #(.MAX_VAL(N_NEURONS-1)) neuron_counter (
        .clk(clk), .rst(rst), .clr(1'b0),
        .en(pixel_at_max_d), .count(neuron_cnt),
        .at_max(neuron_at_max)
    );
    
    // ── NEW: In-Sync Lookup Index to eliminate memory lag ──
    reg [$clog2(N_NEURONS)-1:0] neuron_cnt_lookup;
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            neuron_cnt_lookup <= 0;
        end else if (start_neuron) begin
            neuron_cnt_lookup <= 0;
        end else if ((pixel_cnt == N_INPUTS-1) && en) begin
            if (neuron_cnt_lookup == N_NEURONS-1)
                neuron_cnt_lookup <= 0;
            else
                neuron_cnt_lookup <= neuron_cnt_lookup + 1;
        end
    end
    // Combined weight + bias lookup - both indexed by neuron_cnt
    reg signed [IN_WIDTH-1:0] weight_reg;
    reg signed [IN_WIDTH-1:0] bias_reg;

    always @(*) begin
        case (neuron_cnt_lookup)
            6'd0:  begin weight_reg=FC1_W_0 [pixel_cnt]; bias_reg=FC1_B[0];  end
            6'd1:  begin weight_reg=FC1_W_1 [pixel_cnt]; bias_reg=FC1_B[1];  end
            6'd2:  begin weight_reg=FC1_W_2 [pixel_cnt]; bias_reg=FC1_B[2];  end
            6'd3:  begin weight_reg=FC1_W_3 [pixel_cnt]; bias_reg=FC1_B[3];  end
            6'd4:  begin weight_reg=FC1_W_4 [pixel_cnt]; bias_reg=FC1_B[4];  end
            6'd5:  begin weight_reg=FC1_W_5 [pixel_cnt]; bias_reg=FC1_B[5];  end
            6'd6:  begin weight_reg=FC1_W_6 [pixel_cnt]; bias_reg=FC1_B[6];  end
            6'd7:  begin weight_reg=FC1_W_7 [pixel_cnt]; bias_reg=FC1_B[7];  end
            6'd8:  begin weight_reg=FC1_W_8 [pixel_cnt]; bias_reg=FC1_B[8];  end
            6'd9:  begin weight_reg=FC1_W_9 [pixel_cnt]; bias_reg=FC1_B[9];  end
            6'd10: begin weight_reg=FC1_W_10[pixel_cnt]; bias_reg=FC1_B[10]; end
            6'd11: begin weight_reg=FC1_W_11[pixel_cnt]; bias_reg=FC1_B[11]; end
            6'd12: begin weight_reg=FC1_W_12[pixel_cnt]; bias_reg=FC1_B[12]; end
            6'd13: begin weight_reg=FC1_W_13[pixel_cnt]; bias_reg=FC1_B[13]; end
            6'd14: begin weight_reg=FC1_W_14[pixel_cnt]; bias_reg=FC1_B[14]; end
            6'd15: begin weight_reg=FC1_W_15[pixel_cnt]; bias_reg=FC1_B[15]; end
            6'd16: begin weight_reg=FC1_W_16[pixel_cnt]; bias_reg=FC1_B[16]; end
            6'd17: begin weight_reg=FC1_W_17[pixel_cnt]; bias_reg=FC1_B[17]; end
            6'd18: begin weight_reg=FC1_W_18[pixel_cnt]; bias_reg=FC1_B[18]; end
            6'd19: begin weight_reg=FC1_W_19[pixel_cnt]; bias_reg=FC1_B[19]; end
            6'd20: begin weight_reg=FC1_W_20[pixel_cnt]; bias_reg=FC1_B[20]; end
            6'd21: begin weight_reg=FC1_W_21[pixel_cnt]; bias_reg=FC1_B[21]; end
            6'd22: begin weight_reg=FC1_W_22[pixel_cnt]; bias_reg=FC1_B[22]; end
            6'd23: begin weight_reg=FC1_W_23[pixel_cnt]; bias_reg=FC1_B[23]; end
            6'd24: begin weight_reg=FC1_W_24[pixel_cnt]; bias_reg=FC1_B[24]; end
            6'd25: begin weight_reg=FC1_W_25[pixel_cnt]; bias_reg=FC1_B[25]; end
            6'd26: begin weight_reg=FC1_W_26[pixel_cnt]; bias_reg=FC1_B[26]; end
            6'd27: begin weight_reg=FC1_W_27[pixel_cnt]; bias_reg=FC1_B[27]; end
            6'd28: begin weight_reg=FC1_W_28[pixel_cnt]; bias_reg=FC1_B[28]; end
            6'd29: begin weight_reg=FC1_W_29[pixel_cnt]; bias_reg=FC1_B[29]; end
            6'd30: begin weight_reg=FC1_W_30[pixel_cnt]; bias_reg=FC1_B[30]; end
            6'd31: begin weight_reg=FC1_W_31[pixel_cnt]; bias_reg=FC1_B[31]; end
            6'd32: begin weight_reg=FC1_W_32[pixel_cnt]; bias_reg=FC1_B[32]; end
            6'd33: begin weight_reg=FC1_W_33[pixel_cnt]; bias_reg=FC1_B[33]; end
            6'd34: begin weight_reg=FC1_W_34[pixel_cnt]; bias_reg=FC1_B[34]; end
            6'd35: begin weight_reg=FC1_W_35[pixel_cnt]; bias_reg=FC1_B[35]; end
            6'd36: begin weight_reg=FC1_W_36[pixel_cnt]; bias_reg=FC1_B[36]; end
            6'd37: begin weight_reg=FC1_W_37[pixel_cnt]; bias_reg=FC1_B[37]; end
            6'd38: begin weight_reg=FC1_W_38[pixel_cnt]; bias_reg=FC1_B[38]; end
            6'd39: begin weight_reg=FC1_W_39[pixel_cnt]; bias_reg=FC1_B[39]; end
            6'd40: begin weight_reg=FC1_W_40[pixel_cnt]; bias_reg=FC1_B[40]; end
            6'd41: begin weight_reg=FC1_W_41[pixel_cnt]; bias_reg=FC1_B[41]; end
            6'd42: begin weight_reg=FC1_W_42[pixel_cnt]; bias_reg=FC1_B[42]; end
            6'd43: begin weight_reg=FC1_W_43[pixel_cnt]; bias_reg=FC1_B[43]; end
            6'd44: begin weight_reg=FC1_W_44[pixel_cnt]; bias_reg=FC1_B[44]; end
            6'd45: begin weight_reg=FC1_W_45[pixel_cnt]; bias_reg=FC1_B[45]; end
            6'd46: begin weight_reg=FC1_W_46[pixel_cnt]; bias_reg=FC1_B[46]; end
            6'd47: begin weight_reg=FC1_W_47[pixel_cnt]; bias_reg=FC1_B[47]; end
            6'd48: begin weight_reg=FC1_W_48[pixel_cnt]; bias_reg=FC1_B[48]; end
            6'd49: begin weight_reg=FC1_W_49[pixel_cnt]; bias_reg=FC1_B[49]; end
            6'd50: begin weight_reg=FC1_W_50[pixel_cnt]; bias_reg=FC1_B[50]; end
            6'd51: begin weight_reg=FC1_W_51[pixel_cnt]; bias_reg=FC1_B[51]; end
            6'd52: begin weight_reg=FC1_W_52[pixel_cnt]; bias_reg=FC1_B[52]; end
            6'd53: begin weight_reg=FC1_W_53[pixel_cnt]; bias_reg=FC1_B[53]; end
            6'd54: begin weight_reg=FC1_W_54[pixel_cnt]; bias_reg=FC1_B[54]; end
            6'd55: begin weight_reg=FC1_W_55[pixel_cnt]; bias_reg=FC1_B[55]; end
            6'd56: begin weight_reg=FC1_W_56[pixel_cnt]; bias_reg=FC1_B[56]; end
            6'd57: begin weight_reg=FC1_W_57[pixel_cnt]; bias_reg=FC1_B[57]; end
            6'd58: begin weight_reg=FC1_W_58[pixel_cnt]; bias_reg=FC1_B[58]; end
            6'd59: begin weight_reg=FC1_W_59[pixel_cnt]; bias_reg=FC1_B[59]; end
            6'd60: begin weight_reg=FC1_W_60[pixel_cnt]; bias_reg=FC1_B[60]; end
            6'd61: begin weight_reg=FC1_W_61[pixel_cnt]; bias_reg=FC1_B[61]; end
            6'd62: begin weight_reg=FC1_W_62[pixel_cnt]; bias_reg=FC1_B[62]; end
            6'd63: begin weight_reg=FC1_W_63[pixel_cnt]; bias_reg=FC1_B[63]; end
            default: begin weight_reg=8'sd0; bias_reg=8'sd0; end
        endcase
    end

    mac_unit #(
        .IN_WIDTH(IN_WIDTH), .ACC_WIDTH(ACC_WIDTH),
        .OUT_WIDTH(OUT_WIDTH), .MAX_COUNT(N_INPUTS),
        .SHIFT_VAL(10)
    ) mac (
        .clk    (clk), .rst(rst), .clr(start_neuron), .en(en),
        .data_in(pixel_in), .weight(weight_reg),
        .bias   (bias_reg),
        .acc_out(acc_out), .valid(mac_valid)
    );

    wire signed [OUT_WIDTH-1:0] relu_out;
    relu #(.WIDTH(OUT_WIDTH)) relu_inst (
        .data_in (acc_out),
        .data_out(relu_out)
    );

    buffer #(.DEPTH(N_NEURONS), .WIDTH(OUT_WIDTH)) hidden_buf (
        .clk(clk), .rst(rst),
        .wr_en  (mac_valid),
        .wr_addr(neuron_cnt),
        .wr_data(relu_out),
        .rd_addr(rd_addr),
        .rd_data(hidden_out)
    );

    assign layer1_done = neuron_at_max;

endmodule