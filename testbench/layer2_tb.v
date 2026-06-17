module tb_layer2_datapath;

    parameter IN_WIDTH  = 8;
    parameter ACC_WIDTH = 26;
    parameter OUT_WIDTH = 16;
    parameter N_NEURONS = 3;
    parameter N_HIDDEN  = 4;
    localparam ACC_SHIFT = ACC_WIDTH - OUT_WIDTH;

    // ── DUT signals ──────────────────────────────────────────
    reg                                  clk, rst;
    reg                                  en, start_neuron;
    reg  signed [OUT_WIDTH-1:0]          hidden_in;
    wire [(OUT_WIDTH*N_NEURONS)-1:0]     score_bus;
    wire [5:0]                           hidden_cnt_out;
    wire                                 layer2_done;

    // ── DUT instantiation ─────────────────────────────────────
    layer2_datapath #(
        .IN_WIDTH (IN_WIDTH),
        .ACC_WIDTH(ACC_WIDTH),
        .OUT_WIDTH(OUT_WIDTH),
        .N_NEURONS(N_NEURONS),
        .N_HIDDEN (N_HIDDEN)
    ) dut (
        .clk           (clk),
        .rst           (rst),
        .en            (en),
        .start_neuron  (start_neuron),
        .hidden_in     (hidden_in),
        .score_bus     (score_bus),
        .hidden_cnt_out(hidden_cnt_out),
        .layer2_done   (layer2_done)
    );

    // ── Clock ────────────────────────────────────────────────
    initial clk = 0;
    always #5 clk = ~clk;

    // ── Counters ─────────────────────────────────────────────
    integer pass_count = 0;
    integer fail_count = 0;

    // ── Hidden memory ─────────────────────────────────────────
    reg signed [OUT_WIDTH-1:0] hidden_mem [0:N_HIDDEN-1];

    // ── Helpers ──────────────────────────────────────────────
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

    // ── Score bus helper ──────────────────────────────────────
    function signed [OUT_WIDTH-1:0] get_score;
        input integer idx;
        begin
            get_score = score_bus[(idx*OUT_WIDTH) +: OUT_WIDTH];
        end
    endfunction

    function signed [OUT_WIDTH-1:0] shift_fn;
        input integer raw;
        reg signed [ACC_WIDTH-1:0] tmp;
        begin tmp = raw; shift_fn = tmp >>> ACC_SHIFT; end
    endfunction

    // ── Expected values ───────────────────────────────────────
    wire signed [OUT_WIDTH-1:0] exp_s0 = shift_fn( 610);
    wire signed [OUT_WIDTH-1:0] exp_s1 = shift_fn(-610);
    wire signed [OUT_WIDTH-1:0] exp_s2 = shift_fn(2400);

    // ── Task: run one full layer2 pass ────────────────────────
    task run_layer2;
        integer n, h;
        begin
            // Pulse start_neuron high for 1 cycle to clear counters and write addresses
            @(negedge clk);
            start_neuron = 1;
            @(posedge clk);
            @(negedge clk);
            start_neuron = 0;

            // Stream data into the processing pipeline
            for (n = 0; n < N_NEURONS; n = n + 1) begin
                for (h = 0; h < N_HIDDEN; h = h + 1) begin
                    @(negedge clk);
                    // use hidden_cnt_out as address into hidden_mem
                    hidden_in = hidden_mem[hidden_cnt_out];
                    en        = 1;
                    @(posedge clk);
                end
            end
            
            // Turn off enable and wait for final pipeline writeback to settle
            @(negedge clk);
            en = 0;
            repeat(4) tick;
        end
    endtask

    // ── Stimulus ─────────────────────────────────────────────
    integer i;
    integer done_seen;

    initial begin
        for (i = 0; i < N_HIDDEN; i = i + 1)
            hidden_mem[i] = 16'sd30;

        $display("==============================================");
        $display("  Layer2 Datapath DUT Testbench              ");
        $display("  N_NEURONS=%0d  N_HIDDEN=%0d               ",
                  N_NEURONS, N_HIDDEN);
        $display("  All hidden=30");
        $display("  Expected: s[0]=0  s[1]=-1  s[2]=2         ");
        $display("  argmax → index 2                           ");
        $display("==============================================");
        $display("%-6s | %-48s | %-25s","RESULT","TEST NAME","VALUES");
        $display("--------------------------------------------------------------------------");

        // ── Reset ─────────────────────────────────────────────
        rst=1; en=0; start_neuron=0; hidden_in=0;
        @(negedge clk); rst=0;

        // ── Group 1: Full layer2 run ───────────────────────────
        $display("\n-- Group 1: Full layer2 computation --");

        done_seen = 0;
        fork
            run_layer2;
            begin : watch_done
                forever begin
                    @(posedge clk);
                    if (layer2_done) begin
                        done_seen = 1;
                        disable watch_done;
                    end
                end
            end
        join

        // ── Group 2: Score bus readback ───────────────────────
        $display("\n-- Group 2: Score bus readback --");

        #2;
        check(get_score(0), exp_s0,
              "score[0]: w=+5  b=+10  → 0");
        check(get_score(1), exp_s1,
              "score[1]: w=-5  b=-10  → -1");
        check(get_score(2), exp_s2,
              "score[2]: w=+20 b=0    → 2");

        // ── Group 3: No ReLU at output ────────────────────────
        $display("\n-- Group 3: No ReLU at output layer --");

        check((get_score(1) < 0) ? 1 : 0, 1,
              "score[1] negative - no ReLU clamped it");
        check(get_score(1), -1,
              "score[1]=-1 exact value preserved");

        // ── Group 4: Argmax ───────────────────────────────────
        $display("\n-- Group 4: Argmax on score_bus --");

        begin : argmax_check
            integer max_val, max_idx, j;
            reg signed [OUT_WIDTH-1:0] s;
            max_val = get_score(0);
            max_idx = 0;
            for (j = 1; j < N_NEURONS; j = j + 1) begin
                s = get_score(j);
                if (s > max_val) begin
                    max_val = s;
                    max_idx = j;
                end
            end
            check(max_idx, 2,      "argmax → index 2 (highest score)");
            check(max_val, exp_s2, "argmax value = 2");
        end

        // ── Group 5: layer2_done fired ────────────────────────
        $display("\n-- Group 5: Control signals --");
        check(done_seen, 1,
              "layer2_done pulsed at correct time");

        // ── Group 6: hidden_cnt_out back to zero ──────────────
        $display("\n-- Group 6: hidden_cnt_out resets --");
        tick; tick;
        check(hidden_cnt_out, 0,
              "hidden_cnt_out=0 after computation");

        // ── Group 7: Second run ───────────────────────────────
        $display("\n-- Group 7: Second inference run --");

        // Retained for state scrubbing verification, though start_neuron handles logic resets natively now
        rst=1; tick; rst=0;
        done_seen=0;

        fork
            run_layer2;
            begin : watch_done3
                forever begin
                    @(posedge clk);
                    if (layer2_done) begin
                        done_seen = 1;
                        disable watch_done3;
                    end
                end
            end
        join

        #2;
        check(get_score(2), exp_s2,
              "second run: score[2] same result");
        check(get_score(1), exp_s1,
              "second run: score[1] same result");

        // ── Group 8: rst clears scores ────────────────────────
        $display("\n-- Group 8: rst clears score registers --");

        rst=1; tick; rst=0; #2;
        check(get_score(0), 0, "score[0]=0 after rst");
        check(get_score(2), 0, "score[2]=0 after rst");

        // ── Summary ───────────────────────────────────────────
        $display("\n--------------------------------------------------------------------------");
        $display("TOTAL: %0d tests | %0d PASSED | %0d FAILED",
                 pass_count+fail_count, pass_count, fail_count);
        if (fail_count == 0)
            $display(">> ALL TESTS PASSED - layer2_datapath module correct <<");
        else
            $display(">> %0d FAILED - check lines above <<", fail_count);
        $display("==============================================");
        $finish;
    end

endmodule