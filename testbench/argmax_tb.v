// ============================================================
// Module : tb_argmax
// Project : MLP Inference Accelerator
// Description : Self-checking testbench for argmax.v
//               Vivado-compatible — uses packed score_bus.
// ============================================================

`timescale 1ns/1ps

module tb_argmax;

    parameter NUM_CLASSES = 10;
    parameter WIDTH       = 16;

    // ── DUT signals ─────────────────────────────────────────
    reg  [(WIDTH*NUM_CLASSES)-1:0] score_bus;
    wire [3:0]                     prediction;

    // ── Instantiate DUT ─────────────────────────────────────
    argmax #(
        .NUM_CLASSES (NUM_CLASSES),
        .WIDTH       (WIDTH)
    ) dut (
        .score_bus  (score_bus),
        .prediction (prediction)
    );

    // ── Testbench variables ─────────────────────────────────
    integer pass_count = 0;
    integer fail_count = 0;

    // ── Helper: pack one score value into the bus ────────────
    // Sets score[idx] to val, all others to base_val
    task set_scores_with_winner;
        input signed [WIDTH-1:0] base_val;
        input signed [WIDTH-1:0] winner_val;
        input integer             winner_idx;
        integer k;
        begin
            for (k = 0; k < NUM_CLASSES; k = k + 1)
                score_bus[(k*WIDTH) +: WIDTH] = base_val;
            score_bus[(winner_idx*WIDTH) +: WIDTH] = winner_val;
        end
    endtask

    // ── Helper: set a specific index directly ────────────────
    task set_score;
        input integer             idx;
        input signed [WIDTH-1:0] val;
        begin
            score_bus[(idx*WIDTH) +: WIDTH] = val;
        end
    endtask

    // ── Helper: set all scores to same value ─────────────────
    task set_all;
        input signed [WIDTH-1:0] val;
        integer k;
        begin
            for (k = 0; k < NUM_CLASSES; k = k + 1)
                score_bus[(k*WIDTH) +: WIDTH] = val;
        end
    endtask

    // ── Check task ───────────────────────────────────────────
    task check;
        input [3:0]   expected_pred;
        input [255:0] test_name;
        begin
            #10;
            if (prediction === expected_pred) begin
                $display("PASS | %-38s | predicted=%0d  expected=%0d",
                          test_name, prediction, expected_pred);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL | %-38s | predicted=%0d  expected=%0d  <-- MISMATCH",
                          test_name, prediction, expected_pred);
                fail_count = fail_count + 1;
            end
        end
    endtask

    // ── Stimulus ─────────────────────────────────────────────
    initial begin

        $display("========================================");
        $display("  Argmax Testbench (NUM_CLASSES=%0d)   ", NUM_CLASSES);
        $display("========================================");
        $display("%-6s | %-38s | %-30s", "RESULT","TEST NAME","VALUES");
        $display("------------------------------------------------------------------");

        // ── Group 1: Winner at every index 0-9 ──────────────
        $display("\n-- Group 1: Winner at each index position --");
        set_scores_with_winner(16'sd10, 16'sd100, 0); check(4'd0, "winner at index 0");
        set_scores_with_winner(16'sd10, 16'sd100, 1); check(4'd1, "winner at index 1");
        set_scores_with_winner(16'sd10, 16'sd100, 2); check(4'd2, "winner at index 2");
        set_scores_with_winner(16'sd10, 16'sd100, 3); check(4'd3, "winner at index 3");
        set_scores_with_winner(16'sd10, 16'sd100, 4); check(4'd4, "winner at index 4");
        set_scores_with_winner(16'sd10, 16'sd100, 5); check(4'd5, "winner at index 5");
        set_scores_with_winner(16'sd10, 16'sd100, 6); check(4'd6, "winner at index 6");
        set_scores_with_winner(16'sd10, 16'sd100, 7); check(4'd7, "winner at index 7");
        set_scores_with_winner(16'sd10, 16'sd100, 8); check(4'd8, "winner at index 8");
        set_scores_with_winner(16'sd10, 16'sd100, 9); check(4'd9, "winner at index 9");

        // ── Group 2: Tie ─────────────────────────────────────
        $display("\n-- Group 2: Tie — all scores equal --");
        set_all(16'sd50);
        check(4'd0, "tie: all equal — index 0 wins");

        // ── Group 3: All negative ────────────────────────────
        $display("\n-- Group 3: All scores negative --");
        set_all(-16'sd100);
        set_score(5, -16'sd10);
        check(4'd5, "all negative: least negative wins (idx 5)");

        set_all(-16'sd200);
        set_score(9, -16'sd1);
        check(4'd9, "all negative: winner at index 9");

        // ── Group 4: Single count margin ─────────────────────
        $display("\n-- Group 4: Single count margin --");
        set_scores_with_winner(16'sd99,  16'sd100, 3);
        check(4'd3, "margin of 1: winner at index 3");

        set_scores_with_winner(-16'sd1, 16'sd0, 7);
        check(4'd7, "margin of 1 (0 vs -1): winner at index 7");

        // ── Group 5: Extremes ────────────────────────────────
        $display("\n-- Group 5: Large value extremes --");
        set_scores_with_winner(16'sd0, 16'sd32767, 2);
        check(4'd2, "max positive 32767 at index 2");

        set_all(-16'sd32768);
        set_score(4, 16'sd32767);
        check(4'd4, "32767 vs -32768 spread: index 4");

        // ── Group 6: Realistic inference scores ──────────────
        $display("\n-- Group 6: Realistic inference scores --");

        // Image of digit 3 — score[3] is highest
        set_score(0, -16'sd234);  set_score(1, -16'sd891);
        set_score(2,  16'sd102);  set_score(3,  16'sd1847);
        set_score(4, -16'sd445);  set_score(5,  16'sd312);
        set_score(6, -16'sd778);  set_score(7,  16'sd89);
        set_score(8, -16'sd123);  set_score(9,  16'sd201);
        check(4'd3, "realistic scores: predict digit 3");

        // Image of digit 7 — score[7] is highest
        set_score(0, -16'sd512);  set_score(1,  16'sd78);
        set_score(2, -16'sd334);  set_score(3,  16'sd201);
        set_score(4, -16'sd890);  set_score(5, -16'sd45);
        set_score(6, -16'sd667);  set_score(7,  16'sd2103);
        set_score(8,  16'sd134);  set_score(9,  16'sd445);
        check(4'd7, "realistic scores: predict digit 7");

        // Image of digit 0 — score[0] is highest
        set_score(0,  16'sd1923); set_score(1, -16'sd201);
        set_score(2,  16'sd345);  set_score(3, -16'sd778);
        set_score(4,  16'sd112);  set_score(5, -16'sd334);
        set_score(6,  16'sd89);   set_score(7, -16'sd445);
        set_score(8,  16'sd234);  set_score(9, -16'sd112);
        check(4'd0, "realistic scores: predict digit 0");

        // ── Summary ──────────────────────────────────────────
        $display("\n------------------------------------------------------------------");
        $display("TOTAL: %0d tests | %0d PASSED | %0d FAILED",
                  pass_count + fail_count, pass_count, fail_count);
        if (fail_count == 0)
            $display(">> ALL TESTS PASSED - argmax module is correct <<");
        else
            $display(">> %0d TEST(S) FAILED - check MISMATCH lines above <<", fail_count);
        $display("========================================");
        $finish;
    end

endmodule