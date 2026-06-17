module fsm_controller (
    input  wire clk,
    input  wire rst,
    input  wire start,          // Trigger from external system/processor
    
    // Layer 1 Control Signals
    output reg  l1_en,
    output reg  l1_start_neuron,
    input  wire l1_done,        // From layer1_datapath
    
    // Layer 2 Control Signals
    output reg  l2_en,
    output reg  l2_start_neuron,
    input  wire l2_done,        // From layer2_datapath
    
    // Global Output
    output reg  nn_done         // Signals entire inference is complete
);

    // State Encodings
    localparam IDLE        = 3'd0;
    localparam L1_INIT     = 3'd1;
    localparam L1_RUN      = 3'd2;
    localparam L2_INIT     = 3'd3;
    localparam L2_RUN      = 3'd4;
    localparam COMPLETE    = 3'd5;

    reg [2:0] current_state, next_state;

    // State Register
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            current_state <= IDLE;
        end else begin
            current_state <= next_state;
        end
    end

    // Next State & Output Logic
    always @(*) begin
        // Default assignments to prevent latches
        next_state      = current_state;
        l1_en           = 1'b0;
        l1_start_neuron = 1'b0;
        l2_en           = 1'b0;
        l2_start_neuron = 1'b0;
        nn_done         = 1'b0;

        case (current_state)
            IDLE: begin
                if (start)
                    next_state = L1_INIT;
            end

            L1_INIT: begin
                l1_start_neuron = 1'b1; // Pulse start for Layer 1
                next_state      = L1_RUN;
            end

            L1_RUN: begin
                l1_en = 1'b1; // Keep enable high while running
                if (l1_done)
                    next_state = L2_INIT;
            end

            L2_INIT: begin
                l2_start_neuron = 1'b1; // Pulse start for Layer 2
                next_state      = L2_RUN;
            end

            L2_RUN: begin
                l2_en = 1'b1; // Keep enable high while running
                if (l2_done)
                    next_state = COMPLETE;
            end

            COMPLETE: begin
                nn_done    = 1'b1; // Pulse final done signal
                next_state = IDLE;
            end
            
            default: next_state = IDLE;
        endcase
    end

endmodule