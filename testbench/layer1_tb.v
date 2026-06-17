
// ============================================================
// Module  : tb_layer1_datapath
// ============================================================

module tb_layer1_datapath;

    parameter IN_WIDTH  = 8;
    parameter ACC_WIDTH = 26;
    parameter OUT_WIDTH = 16;
    parameter N_NEURONS = 4;
    parameter N_INPUTS  = 8;
    localparam ACC_SHIFT = ACC_WIDTH - OUT_WIDTH;
    localparam TOTAL_CYCLES = N_NEURONS * N_INPUTS; // 32

    reg                         clk, rst;
    reg                         en, start_neuron;
    reg  signed [IN_WIDTH-1:0]  pixel_in;
    reg  [5:0]                  rd_addr;
    wire signed [OUT_WIDTH-1:0] hidden_out;
    wire                        layer1_done;

    layer1_datapath #(
        .IN_WIDTH (IN_WIDTH),
        .ACC_WIDTH(ACC_WIDTH),
        .OUT_WIDTH(OUT_WIDTH),
        .N_NEURONS(N_NEURONS),
        .N_INPUTS (N_INPUTS)
    ) dut (
        .clk         (clk),
        .rst         (rst),
        .en          (en),
        .start_neuron(start_neuron),
        .pixel_in    (pixel_in),
        .rd_addr     (rd_addr),
        .hidden_out  (hidden_out),
        .layer1_done (layer1_done)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    integer pass_count = 0;
    integer fail_count = 0;
    integer i, c;
    integer done_seen;

    reg signed [IN_WIDTH-1:0] pixel_mem [0:N_INPUTS-1];

    task tick;
        begin @(posedge clk); @(negedge clk); end
    endtask

    task check;
        input integer  got;
        input integer  exp;
        input [255:0]  label;
        begin
            if (got === exp) begin
                $display("PASS | %-48s | got=%6d  exp=%6d", label, got, exp);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL | %-48s | got=%6d  exp=%6d  <--", label, got, exp);
                fail_count = fail_count + 1;
            end
        end
    endtask

    function signed [OUT_WIDTH-1:0] shift_fn;
        input integer raw;
        reg signed [ACC_WIDTH-1:0] tmp;
        begin tmp = raw; shift_fn = tmp >>> ACC_SHIFT; end
    endfunction

    function signed [OUT_WIDTH-1:0] relu_fn;
        input signed [OUT_WIDTH-1:0] x;
        begin relu_fn = x[OUT_WIDTH-1] ? 0 : x; end
    endfunction

    wire signed [OUT_WIDTH-1:0] exp_h0 = relu_fn(shift_fn( 4005));
    wire signed [OUT_WIDTH-1:0] exp_h1 = relu_fn(shift_fn(-4005));
    wire signed [OUT_WIDTH-1:0] exp_h2 = relu_fn(shift_fn( 8000));
    wire signed [OUT_WIDTH-1:0] exp_h3 = relu_fn(shift_fn(-1990));

    task run_layer1;
        begin
            for (c = 0; c < TOTAL_CYCLES; c = c + 1) begin
                @(negedge clk);
                pixel_in = pixel_mem[c % N_INPUTS];
                en = 1;
            end

            repeat(4) begin
                @(negedge clk);
                pixel_in = 0;
                en = 1;
            end

            @(negedge clk);
            en = 0;
        end
    endtask

    initial begin
        for (i = 0; i < N_INPUTS; i = i + 1)
            pixel_mem[i] = 8'sd50;

        $display("==============================================");
        $display("  Layer1 Datapath DUT Testbench              ");
        $display("  N_NEURONS=%0d  N_INPUTS=%0d  ACC_SHIFT=%0d ", N_NEURONS, N_INPUTS, ACC_SHIFT);
        $display("  All pixels=50");
        $display("  Expected: h[0]=%0d h[1]=%0d h[2]=%0d h[3]=%0d", exp_h0, exp_h1, exp_h2, exp_h3);
        $display("==============================================");
        $display("%-6s | %-48s | %-25s","RESULT","TEST NAME","VALUES");
        $display("--------------------------------------------------------------------------");

        rst=1; en=0; start_neuron=0; pixel_in=0; rd_addr=0;
        @(negedge clk); rst=0;

        $display("\n-- Group 1: Full layer1 computation --");
        done_seen=0;

        fork
            run_layer1;
            begin : watch_done
                forever begin
                    @(posedge clk);
                    if (layer1_done) begin
                        done_seen=1;
                        disable watch_done;
                    end
                end
            end
        join

        repeat(6) tick;

        $display("\n-- Group 2: Hidden buffer readback --");
        rd_addr=0; #2; check(hidden_out, exp_h0, "hidden[0]: relu(3)=3");
        rd_addr=1; #2; check(hidden_out, exp_h1, "hidden[1]: relu(-4)=0");
        rd_addr=2; #2; check(hidden_out, exp_h2, "hidden[2]: relu(7)=7");
        rd_addr=3; #2; check(hidden_out, exp_h3, "hidden[3]: relu(-2)=0");

        $display("\n-- Group 3: ReLU behaviour --");
        rd_addr=1; #2; check((hidden_out >= 0) ? 1 : 0, 1, "hidden[1] non-negative");
        rd_addr=3; #2; check((hidden_out >= 0) ? 1 : 0, 1, "hidden[3] non-negative");
        rd_addr=0; #2; check((hidden_out > 0)  ? 1 : 0, 1, "hidden[0] positive");
        rd_addr=2; #2; check((hidden_out > 0)  ? 1 : 0, 1, "hidden[2] positive");

        $display("\n-- Group 4: Control signals --");
        check(done_seen, 1, "layer1_done pulsed");

        $display("\n-- Group 5: Second inference run --");
        rst=1; tick; rst=0;
        done_seen=0;

        fork
            run_layer1;
            begin : watch_done2
                forever begin
                    @(posedge clk);
                    if (layer1_done) begin
                        done_seen=1;
                        disable watch_done2;
                    end
                end
            end
        join

        repeat(6) tick;
        rd_addr=0; #2; check(hidden_out, exp_h0, "second run: hidden[0]");
        rd_addr=2; #2; check(hidden_out, exp_h2, "second run: hidden[2]");

        $display("\n-- Group 6: rst clears buffer --");
        rst=1; tick; rst=0;
        rd_addr=0; #2; check(hidden_out, 0, "hidden[0]=0 after rst");
        rd_addr=2; #2; check(hidden_out, 0, "hidden[2]=0 after rst");

        $display("\n--------------------------------------------------------------------------");
        $display("TOTAL: %0d tests | %0d PASSED | %0d FAILED", pass_count+fail_count, pass_count, fail_count);
        if (fail_count == 0)
            $display(">> ALL TESTS PASSED - layer1_datapath correct <<");
        else
            $display(">> %0d FAILED <<", fail_count);
        $display("==============================================");
        $finish;
    end

endmodule