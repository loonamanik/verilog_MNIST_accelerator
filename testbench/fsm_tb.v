module tb_fsm_controller;

    // Inputs
    reg clk;
    reg rst;
    reg start;
    reg l1_done;
    reg l2_done;

    // Outputs
    wire l1_en;
    wire l1_start_neuron;
    wire l2_en;
    wire l2_start_neuron;
    wire nn_done;

    // Instantiate the DUT
    fsm_controller dut (
        .clk(clk),
        .rst(rst),
        .start(start),
        .l1_en(l1_en),
        .l1_start_neuron(l1_start_neuron),
        .l1_done(l1_done),
        .l2_en(l2_en),
        .l2_start_neuron(l2_start_neuron),
        .l2_done(l2_done),
        .nn_done(nn_done)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Test sequence
    initial begin
        // Initialize Inputs
        rst = 1;
        start = 0;
        l1_done = 0;
        l2_done = 0;

        $display("Starting FSM verification...");

        // Release reset
        #20;
        rst = 0;
        #10;

        // Trigger start
        $display("Triggering Start at time %0t", $time);
        start = 1;
        #10;
        start = 0; // Pulse start

        // Wait for Layer 1 to initialize and run
        wait(l1_start_neuron == 1'b1);
        $display("L1_INIT state reached: l1_start_neuron pulsed");
        
        wait(l1_en == 1'b1);
        $display("L1_RUN state reached: l1_en is high");

        // Simulate Layer 1 taking time to compute
        #50;
        $display("Simulating l1_done pulse at time %0t", $time);
        l1_done = 1;
        #10;
        l1_done = 0;

        // Wait for Layer 2 to initialize and run
        wait(l2_start_neuron == 1'b1);
        $display("L2_INIT state reached: l2_start_neuron pulsed");

        wait(l2_en == 1'b1);
        $display("L2_RUN state reached: l2_en is high");

        // Simulate Layer 2 taking time to compute
        #40;
        $display("Simulating l2_done pulse at time %0t", $time);
        l2_done = 1;
        #10;
        l2_done = 0;

        // Check for completion
        wait(nn_done == 1'b1);
        $display("COMPLETE state reached: nn_done is high at time %0t", $time);

        #20;
        $display("All states verified successfully!");
        $finish;
    end

endmodule