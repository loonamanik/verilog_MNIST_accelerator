

module tb_nn_top;

    // Parameters matching the top module
    parameter IN_WIDTH   = 8;
    parameter ACC_WIDTH  = 26;
    parameter OUT_WIDTH  = 16;
    parameter L1_INPUTS  = 784;
    parameter L1_NEURONS = 64;
    parameter L2_NEURONS = 10;

    // Signals
    reg  clk;
    reg  rst;
    reg  start;
    reg  signed [IN_WIDTH-1:0] pixel_in;
    
    wire [(OUT_WIDTH*L2_NEURONS)-1:0] score_bus;
    wire [3:0] prediction;
    wire nn_done;

    // Instantiate Top Module
    nn_top #(
        .IN_WIDTH(IN_WIDTH),
        .ACC_WIDTH(ACC_WIDTH),
        .OUT_WIDTH(OUT_WIDTH),
        .L1_INPUTS(L1_INPUTS),
        .L1_NEURONS(L1_NEURONS),
        .L2_NEURONS(L2_NEURONS)
    ) dut (
        .clk(clk),
        .rst(rst),
        .start(start),
        .pixel_in(pixel_in),
        .score_bus(score_bus),
        .prediction(prediction),
        .nn_done(nn_done)
    );

    // Simulated Image Memory (784 pixels)
    reg [7:0] image_mem [0:783];

    // Clock Generation
    initial clk = 0;
    always #5 clk = ~clk;

    // Feeding Control Registers
    reg tb_feeding;
    integer pixel_idx;

    initial begin
        // 1. Load the synthetic image into memory
        // Note: Make sure test_image.mem is in your simulation directory
        $readmemh("test_image.mem", image_mem);

        // 2. Initialize signals
        rst = 1;
        start = 0;
        pixel_in = 0;
        tb_feeding = 0;
        pixel_idx = 0;

        // 3. Reset the system
        #20;
        @(negedge clk);
        rst = 0;
        #20;

        // 4. Trigger Start
        $display("--------------------------------------");
        $display("Starting Neural Network Inference...");
        @(posedge clk);
        start <= 1;
        
        // 5. Turn off start and begin feeding pixels
        @(posedge clk);
        start <= 0;
        tb_feeding <= 1;

        // 6. Wait for the inference to complete
        wait(nn_done == 1'b1);
        $display("--------------------------------------");
        $display("INFERENCE COMPLETE!");
        $display("Predicted Digit: %0d", prediction);
        $display("--------------------------------------");
        
        // Wait a few cycles to observe final waveforms, then finish
        
        $finish;
    end

    // ── Pixel Feeder Logic ──────────────────────────────
    // This perfectly matches the timing of the FSM and Layer 1 Datapath
    // ── Fixed Pixel Feeder Logic ──────────────────────────────
    // Listens to the internal hardware state to loop the image pixels 64 times
    // ── Pure Testbench Pixel Feeder Logic ──────────────────────────────
    integer neurons_processed;

    always @(posedge clk) begin
        if (rst) begin
            pixel_idx         <= 0;
            pixel_in          <= 8'd0;
            tb_feeding        <= 0;
            neurons_processed <= 0;
        end else if (start) begin
            tb_feeding        <= 1;
            pixel_idx         <= 0;
            neurons_processed <= 0;
        end else if (tb_feeding) begin
            // 1. Drive the current pixel
            pixel_in <= image_mem[pixel_idx];
            
            // 2. Manage local counters
            if (pixel_idx < L1_INPUTS - 1) begin
                pixel_idx <= pixel_idx + 1;
            end else begin
                // We reached 783! One entire neuron calculation is fed.
                pixel_idx         <= 0; 
                neurons_processed <= neurons_processed + 1;
            end
            
            // 3. Stop feeding safely when all 64 neurons have received the image
            if (neurons_processed == L1_NEURONS) begin
                tb_feeding <= 0;
                pixel_in   <= 8'd0;
            end
        end
    end

endmodule