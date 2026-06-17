module nn_top #(
    // Global Datapath Parameters
    parameter IN_WIDTH   = 8,
    parameter ACC_WIDTH  = 26,
    parameter OUT_WIDTH  = 16,
    
    // Network Architecture Parameters
    parameter L1_INPUTS  = 784,
    parameter L1_NEURONS = 64,
    parameter L2_NEURONS = 10
)(
    input  wire                               clk,
    input  wire                               rst,
    input  wire                               start,
    input  wire signed [IN_WIDTH-1:0]         pixel_in,
    
    // Output
    output wire [(OUT_WIDTH*L2_NEURONS)-1:0]  score_bus,  // Kept for debugging/verification
    output wire [3:0]                         prediction, // The final predicted digit (0-9)
    output wire                               nn_done
);

    // ── Internal Wires: FSM Control Signals ───────────────
    wire l1_en;
    wire l1_start_neuron;
    wire l1_done;
    
    wire l2_en;
    wire l2_start_neuron;
    wire l2_done;

    // ── Internal Wires: Layer 1 to Layer 2 Bridge ─────────
    wire [5:0]                  hidden_addr; // L2 requests address, L1 receives it
    wire signed [OUT_WIDTH-1:0] hidden_data; // L1 outputs data, L2 receives it

    // ── FSM Controller ────────────────────────────────────
    fsm_controller controller (
        .clk            (clk),
        .rst            (rst),
        .start          (start),
        .l1_en          (l1_en),
        .l1_start_neuron(l1_start_neuron),
        .l1_done        (l1_done),
        .l2_en          (l2_en),
        .l2_start_neuron(l2_start_neuron),
        .l2_done        (l2_done),
        .nn_done        (nn_done)
    );

    // ── Layer 1 Datapath ──────────────────────────────────
    layer1_datapath #(
        .IN_WIDTH  (IN_WIDTH),
        .ACC_WIDTH (ACC_WIDTH),
        .OUT_WIDTH (OUT_WIDTH),
        .N_NEURONS (L1_NEURONS),
        .N_INPUTS  (L1_INPUTS)
    ) layer1 (
        .clk         (clk),
        .rst         (rst),
        .en          (l1_en),
        .start_neuron(l1_start_neuron),
        .pixel_in    (pixel_in),
        .rd_addr     (hidden_addr),   // Driven by Layer 2
        .hidden_out  (hidden_data),   // Drives Layer 2
        .layer1_done (l1_done)        // Drives FSM
    );

    // ── Layer 2 Datapath ──────────────────────────────────
    layer2_datapath #(
        .IN_WIDTH  (IN_WIDTH),
        .ACC_WIDTH (ACC_WIDTH),
        .OUT_WIDTH (OUT_WIDTH),
        .N_NEURONS (L2_NEURONS),
        .N_HIDDEN  (L1_NEURONS)
    ) layer2 (
        .clk           (clk),
        .rst           (rst),
        .en            (l2_en),
        .start_neuron  (l2_start_neuron),
        .hidden_in     (hidden_data), // Driven by Layer 1
        .score_bus     (score_bus),   // Drives top-level and argmax
        .hidden_cnt_out(hidden_addr), // Drives Layer 1
        .layer2_done   (l2_done)      // Drives FSM
    );

    // ── Argmax (Final Classification) ─────────────────────
    argmax #(
        .NUM_CLASSES(L2_NEURONS),
        .WIDTH      (OUT_WIDTH)
    ) classifier (
        .score_bus (score_bus),
        .prediction(prediction)
    );

endmodule