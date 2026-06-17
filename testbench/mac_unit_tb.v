`timescale 1ns/1ps

// ============================================================
// Module  : tb_mac_unit
// Project : MLP Inference Accelerator
// Strategy: Drive ALL inputs on negedge (mid-cycle).
//           Sample ALL outputs on negedge AFTER posedge where
//           valid fires. This guarantees setup/hold margins.
//
//  Timeline per cycle:
//  ____      ____
//      |____|
//  ^ posedge: FF captures data_in, weight, en
//       ^ negedge: drive next inputs here (safe, not near posedge)
// ============================================================

module tb_mac_unit;

    // ── Parameters ───────────────────────────────────────────
    parameter IN_WIDTH        = 8;
    parameter ACC_WIDTH       = 26;
    parameter OUT_WIDTH       = 16;
    parameter MAX_COUNT_SMALL = 4;
    localparam ACC_SHIFT      = ACC_WIDTH - OUT_WIDTH;  // 10

    // ── DUT signals ──────────────────────────────────────────
    reg                         clk;
    reg                         rst;
    reg                         clr;
    reg                         en;
    reg  signed [IN_WIDTH-1:0]  data_in;
    reg  signed [IN_WIDTH-1:0]  weight;
    wire signed [OUT_WIDTH-1:0] acc_out;
    wire                        valid;

    // ── DUT instantiation ────────────────────────────────────
    mac_unit #(
        .IN_WIDTH  (IN_WIDTH),
        .ACC_WIDTH (ACC_WIDTH),
        .OUT_WIDTH (OUT_WIDTH),
        .MAX_COUNT (MAX_COUNT_SMALL)
    ) dut (
        .clk     (clk),
        .rst     (rst),
        .clr     (clr),
        .en      (en),
        .data_in (data_in),
        .weight  (weight),
        .acc_out (acc_out),
        .valid   (valid)
    );

    // ── Clock: 10ns period ───────────────────────────────────
    initial clk = 0;
    always #5 clk = ~clk;

    // ── Counters ─────────────────────────────────────────────
    integer pass_count = 0;
    integer fail_count = 0;

    // ── Expected value helper ────────────────────────────────
    function signed [OUT_WIDTH-1:0] expected_out;
        input integer raw_sum;
        reg signed [ACC_WIDTH-1:0] tmp;
        begin
            tmp          = raw_sum[ACC_WIDTH-1:0];
            expected_out = tmp >>> ACC_SHIFT;
        end
    endfunction

    // ── Clocking helpers ─────────────────────────────────────
    // One full clock tick: posedge captures, then we're on negedge
    task one_clk;
        begin
            @(posedge clk); // FF samples here
            @(negedge clk); // we drive here — half period later
        end
    endtask

    // ── Reset ────────────────────────────────────────────────
    task do_reset;
        begin
            rst = 1; clr = 0; en = 0;
            data_in = 0; weight = 0;
            one_clk;
            rst = 0;
        end
    endtask

    // ── Clear accumulator ────────────────────────────────────
    task do_clr;
        begin
            clr = 1; en = 0; data_in = 0; weight = 0;
            one_clk;
            clr = 0;
        end
    endtask

    // ── Feed MAX_COUNT_SMALL MAC cycles ──────────────────────
    // inputs must be arrays — Verilog-2001 doesn't support
    // array arguments so we pass them via module-level regs
    // and call feed_cycle for each entry.
    reg signed [IN_WIDTH-1:0] d_arr [0:3];
    reg signed [IN_WIDTH-1:0] w_arr [0:3];

    task feed_all;
        integer k;
        begin
            for (k = 0; k < MAX_COUNT_SMALL; k = k + 1) begin
                // Drive on negedge (we're already on negedge
                // from previous one_clk or do_clr)
                data_in = d_arr[k];
                weight  = w_arr[k];
                en      = 1;
                one_clk; // posedge clocks this in, land on negedge
            end
            en = 0;
        end
    endtask

    // ── Wait for valid, sample acc_out, check ────────────────
    // We are on negedge when this is called.
    // valid is a registered output — goes high on posedge.
    // We wait for that posedge, then sample on the next negedge.
    task check_result;
        input signed [OUT_WIDTH-1:0] expected;
        input [255:0]                label;
        integer timeout;
        reg found;
        begin
            found   = 0;
            timeout = 0;
            // We need to wait for posedge where valid=1
            // Currently on negedge — one more posedge coming up
            repeat (20) begin
                @(posedge clk);
                if (valid && !found) begin
                    @(negedge clk); // let acc_out fully settle
                    found = 1;
                    if (acc_out === expected) begin
                        $display("PASS | %-42s | acc_out=%6d  expected=%6d",
                                  label, acc_out, expected);
                        pass_count = pass_count + 1;
                    end else begin
                        $display("FAIL | %-42s | acc_out=%6d  expected=%6d  <--",
                                  label, acc_out, expected);
                        fail_count = fail_count + 1;
                    end
                end
            end
            if (!found) begin
                $display("FAIL | %-42s | valid never asserted (timeout)", label);
                fail_count = fail_count + 1;
                @(negedge clk); // re-align to negedge for next test
            end
        end
    endtask

    // ── Stimulus ─────────────────────────────────────────────
    initial begin
        // start on a known edge
        rst = 0; clr = 0; en = 0; data_in = 0; weight = 0;
        @(negedge clk); // align to negedge before anything

        $display("============================================");
        $display("  MAC Unit Testbench (MAX_COUNT=%0d)       ", MAX_COUNT_SMALL);
        $display("  ACC_SHIFT=%0d  expected=raw>>>%0d        ", ACC_SHIFT, ACC_SHIFT);
        $display("============================================");
        $display("%-6s | %-42s | %-35s","RESULT","TEST NAME","VALUES");
        $display("--------------------------------------------------------------------------");

        // ── Group 1: Basic positive accumulation ─────────────
        $display("\n-- Group 1: Basic positive accumulation --");

        // 4x(50*50=2500) raw=10000
        do_reset; do_clr;
        d_arr[0]=8'sd50; w_arr[0]=8'sd50;
        d_arr[1]=8'sd50; w_arr[1]=8'sd50;
        d_arr[2]=8'sd50; w_arr[2]=8'sd50;
        d_arr[3]=8'sd50; w_arr[3]=8'sd50;
        feed_all;
        check_result(expected_out(10000), "4x(50*50): raw=10000");

        // 4x(100*100=10000) raw=40000
        do_clr;
        d_arr[0]=8'sd100; w_arr[0]=8'sd100;
        d_arr[1]=8'sd100; w_arr[1]=8'sd100;
        d_arr[2]=8'sd100; w_arr[2]=8'sd100;
        d_arr[3]=8'sd100; w_arr[3]=8'sd100;
        feed_all;
        check_result(expected_out(40000), "4x(100*100): raw=40000");

        // ── Group 2: Negative weights ─────────────────────────
        $display("\n-- Group 2: Negative weights --");

        // 4x(50*-50=-2500) raw=-10000
        do_clr;
        d_arr[0]=8'sd50; w_arr[0]=-8'sd50;
        d_arr[1]=8'sd50; w_arr[1]=-8'sd50;
        d_arr[2]=8'sd50; w_arr[2]=-8'sd50;
        d_arr[3]=8'sd50; w_arr[3]=-8'sd50;
        feed_all;
        check_result(expected_out(-10000), "4x(50*-50): raw=-10000");

        // ── Group 3: Negative inputs ──────────────────────────
        $display("\n-- Group 3: Negative inputs --");

        // 4x(-30*40=-1200) raw=-4800
        do_clr;
        d_arr[0]=-8'sd30; w_arr[0]=8'sd40;
        d_arr[1]=-8'sd30; w_arr[1]=8'sd40;
        d_arr[2]=-8'sd30; w_arr[2]=8'sd40;
        d_arr[3]=-8'sd30; w_arr[3]=8'sd40;
        feed_all;
        check_result(expected_out(-4800), "4x(-30*40): raw=-4800");

        // ── Group 4: Mixed signs cancelling ───────────────────
        $display("\n-- Group 4: Mixed signs cancelling --");

        // 2x(100*100) + 2x(-100*100) raw=0
        do_clr;
        d_arr[0]= 8'sd100; w_arr[0]= 8'sd100;
        d_arr[1]= 8'sd100; w_arr[1]= 8'sd100;
        d_arr[2]=-8'sd100; w_arr[2]= 8'sd100;
        d_arr[3]=-8'sd100; w_arr[3]= 8'sd100;
        feed_all;
        check_result(expected_out(0), "mixed cancel: raw=0");

        // ── Group 5: clr resets mid-computation ───────────────
        $display("\n-- Group 5: clr resets mid-computation --");

        // Feed 2 dirty cycles, then clr, then 4 clean cycles
        do_reset;
        // dirty cycles — should be discarded
        data_in=8'sd100; weight=8'sd100; en=1; one_clk;
        data_in=8'sd100; weight=8'sd100; en=1; one_clk;
        en=0;
        do_clr;
        // clean 4x(50*50) after clr → raw=10000
        d_arr[0]=8'sd50; w_arr[0]=8'sd50;
        d_arr[1]=8'sd50; w_arr[1]=8'sd50;
        d_arr[2]=8'sd50; w_arr[2]=8'sd50;
        d_arr[3]=8'sd50; w_arr[3]=8'sd50;
        feed_all;
        check_result(expected_out(10000), "clr discards previous cycles");

        // ── Group 6: valid pulse timing ───────────────────────
        $display("\n-- Group 6: valid pulse timing --");
        begin : valid_timing
            integer cyc;
            integer vcyc;
            integer vseen;
            vcyc  = -1;
            vseen =  0;
            do_reset; do_clr;
            for (cyc = 0; cyc < MAX_COUNT_SMALL; cyc = cyc + 1) begin
                data_in = 8'sd1; weight = 8'sd1; en = 1;
                @(posedge clk);
                if (valid) begin vcyc = cyc; vseen = 1; end
                @(negedge clk);
            end
            en = 0;
            if (vseen && vcyc == MAX_COUNT_SMALL-1) begin
                $display("PASS | %-42s | valid on cycle %0d (correct)",
                          "valid on last cycle only", vcyc);
                pass_count = pass_count + 1;
            end else if (!vseen) begin
                $display("FAIL | %-42s | valid never asserted",
                          "valid on last cycle only");
                fail_count = fail_count + 1;
            end else begin
                $display("FAIL | %-42s | valid on cycle %0d expected %0d",
                          "valid on last cycle only", vcyc, MAX_COUNT_SMALL-1);
                fail_count = fail_count + 1;
            end
        end

        // valid must deassert next cycle
        @(posedge clk);
        @(negedge clk);
        if (!valid) begin
            $display("PASS | %-42s | correctly low","valid deasserts after pulse");
            pass_count = pass_count + 1;
        end else begin
            $display("FAIL | %-42s | stayed high unexpectedly","valid deasserts after pulse");
            fail_count = fail_count + 1;
        end

        // ── Group 7: Zero inputs ─────────────────────────────
        $display("\n-- Group 7: Zero inputs --");
        do_clr;
        d_arr[0]=8'sd0; w_arr[0]=8'sd0;
        d_arr[1]=8'sd0; w_arr[1]=8'sd0;
        d_arr[2]=8'sd0; w_arr[2]=8'sd0;
        d_arr[3]=8'sd0; w_arr[3]=8'sd0;
        feed_all;
        check_result(expected_out(0), "all zero inputs: raw=0");

        // ── Group 8: Max values ───────────────────────────────
        $display("\n-- Group 8: Max input values --");
        // 4x(127*127=16129) raw=64516
        do_clr;
        d_arr[0]=8'sd127; w_arr[0]=8'sd127;
        d_arr[1]=8'sd127; w_arr[1]=8'sd127;
        d_arr[2]=8'sd127; w_arr[2]=8'sd127;
        d_arr[3]=8'sd127; w_arr[3]=8'sd127;
        feed_all;
        check_result(expected_out(64516), "4x(127*127): raw=64516");

        // ── Summary ──────────────────────────────────────────
        $display("\n--------------------------------------------------------------------------");
        $display("TOTAL: %0d tests | %0d PASSED | %0d FAILED",
                  pass_count+fail_count, pass_count, fail_count);
        if (fail_count == 0)
            $display(">> ALL TESTS PASSED - mac_unit is correct <<");
        else
            $display(">> %0d TEST(S) FAILED - check lines above <<", fail_count);
        $display("============================================");
        $finish;
    end

endmodule