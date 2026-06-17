// ============================================================
// Module : tb_relu
// Project : MLP Inference Accelerator
// Description : Self-checking testbench for relu.v
//               Tests negative, positive, zero, max, min,
//               and boundary values.
//               Prints PASS or FAIL for every test case.
//               Prints final summary at the end.
// ============================================================

`timescale 1ns/1ps

module tb_relu;

    // ── Parameters ──────────────────────────────────────────
    parameter WIDTH = 16;

    // ── DUT signals ─────────────────────────────────────────
    reg  signed [WIDTH-1:0] data_in;
    wire signed [WIDTH-1:0] data_out;

    // ── Instantiate DUT ─────────────────────────────────────
    relu #(.WIDTH(WIDTH)) dut (
        .data_in  (data_in),
        .data_out (data_out)
    );

    // ── Testbench variables ─────────────────────────────────
    integer pass_count = 0;
    integer fail_count = 0;
    reg signed [WIDTH-1:0] expected;

    // ── Task: check one test case ────────────────────────────
    // Applies input, computes expected, compares, prints result
    task apply_and_check;
        input signed [WIDTH-1:0] test_input;
        input signed [WIDTH-1:0] test_expected;
        input [127:0] test_name;      // label for display
        begin
            data_in  = test_input;
            expected = test_expected;
            #10;                      // let combinational logic settle

            if (data_out === expected) begin
                $display("PASS | %-25s | in=%6d  out=%6d  expected=%6d",
                          test_name, data_in, data_out, expected);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL | %-25s | in=%6d  out=%6d  expected=%6d  <-- MISMATCH",
                          test_name, data_in, data_out, expected);
                fail_count = fail_count + 1;
            end
        end
    endtask

    // ── Stimulus ─────────────────────────────────────────────
    initial begin

        $display("========================================");
        $display("   ReLU Testbench  (WIDTH=%0d)         ", WIDTH);
        $display("========================================");
        $display("%-6s | %-25s | %-50s", "RESULT", "TEST NAME", "VALUES");
        $display("----------------------------------------------------------------------");

        // ── Group 1: Core behaviour ──────────────────────────

        // Positive input → must pass through unchanged
        apply_and_check(16'sd100,   16'sd100,   "positive: 100"         );
        apply_and_check(16'sd1,     16'sd1,     "positive: 1"           );
        apply_and_check(16'sd32767, 16'sd32767, "max positive (32767)"  );

        // Zero → must pass through (0 is non-negative)
        apply_and_check(16'sd0,     16'sd0,     "zero"                  );

        // Negative input → must output 0
        apply_and_check(-16'sd1,    16'sd0,     "negative: -1"          );
        apply_and_check(-16'sd100,  16'sd0,     "negative: -100"        );
        apply_and_check(-16'sd32768,16'sd0,     "min (most negative)"   );

        // ── Group 2: Boundary values ─────────────────────────

        // One above and one below zero
        apply_and_check(16'sd1,     16'sd1,     "boundary: +1"          );
        apply_and_check(-16'sd1,    16'sd0,     "boundary: -1"          );

        // ── Group 3: Typical MAC accumulator outputs ─────────
        // In Q1.7 format: 128 = 1.0, 64 = 0.5, -64 = -0.5
        apply_and_check(16'sd128,   16'sd128,   "Q1.7: +1.0 (128)"      );
        apply_and_check(16'sd64,    16'sd64,    "Q1.7: +0.5 (64)"       );
        apply_and_check(-16'sd64,   16'sd0,     "Q1.7: -0.5 (-64)"      );
        apply_and_check(-16'sd128,  16'sd0,     "Q1.7: -1.0 (-128)"     );
        apply_and_check(16'sd256,   16'sd256,   "Q1.7: +2.0 (256)"      );
        apply_and_check(-16'sd256,  16'sd0,     "Q1.7: -2.0 (-256)"     );

        // ── Summary ──────────────────────────────────────────
        $display("----------------------------------------------------------------------");
        $display("TOTAL: %0d tests | %0d PASSED | %0d FAILED", 
                  pass_count + fail_count, pass_count, fail_count);

        if (fail_count == 0)
            $display(">> ALL TESTS PASSED - relu module is correct <<");
        else
            $display(">> %0d TEST(S) FAILED - check MISMATCH lines above <<", fail_count);

        $display("========================================");
        $finish;
    end

endmodule