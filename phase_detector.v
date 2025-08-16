`timescale 1ns / 1ps

module phase_detector #(
    parameter INPUT_WIDTH = 16,
    parameter PHASE_WIDTH = 8,
    parameter LUT_SIZE = 256
)(
    input clk,
    input rst,
    input signed [INPUT_WIDTH-1:0] i_in,
    input signed [INPUT_WIDTH-1:0] q_in,
    input valid_in,
    output reg [PHASE_WIDTH-1:0] phase_out,
    output reg valid_out
);

    // Phase lookup table (atan2 approximation)
    reg [PHASE_WIDTH-1:0] atan_lut [0:LUT_SIZE-1];
    
    // Internal signals
    reg signed [INPUT_WIDTH-1:0] i_abs, q_abs;
    reg [7:0] lut_addr;
    reg [1:0] quadrant;
    reg [PHASE_WIDTH-1:0] raw_phase;
    
    // Initialize LUT with atan2 values
    initial begin
        integer k;
        real angle;
        for (k = 0; k < LUT_SIZE; k = k + 1) begin
            angle = $atan2(k, LUT_SIZE) * 128.0 / 3.14159265;
            atan_lut[k] = $rtoi(angle);
        end
    end
    
    // Pipeline stage 1: Determine quadrant and compute absolute values
    always @(posedge clk) begin
        if (rst) begin
            valid_out <= 0;
        end else begin
            valid_out <= valid_in;
            
            if (valid_in) begin
                // Determine quadrant
                quadrant <= {q_in[INPUT_WIDTH-1], i_in[INPUT_WIDTH-1]};
                
                // Compute absolute values
                i_abs <= (i_in[INPUT_WIDTH-1]) ? -i_in : i_in;
                q_abs <= (q_in[INPUT_WIDTH-1]) ? -q_in : q_in;
            end
        end
    end
    
    // Pipeline stage 2: Compute LUT address and lookup
    always @(posedge clk) begin
        if (valid_out) begin
            // Avoid division by zero
            if (i_abs == 0) begin
                lut_addr <= LUT_SIZE - 1;
            end else begin
                // Compute q/i ratio scaled to LUT range
                lut_addr <= (q_abs * LUT_SIZE) / (i_abs + 1);
            end
            
            // Lookup base phase
            raw_phase <= atan_lut[lut_addr];
            
            // Adjust for quadrant
            case (quadrant)
                2'b00: phase_out <= raw_phase;                    // Q1: 0-90°
                2'b01: phase_out <= 8'd128 - raw_phase;          // Q2: 90-180°
                2'b11: phase_out <= 8'd128 + raw_phase;          // Q3: 180-270°
                2'b10: phase_out <= 8'd256 - raw_phase;          // Q4: 270-360°
            endcase
        end
    end
endmodule