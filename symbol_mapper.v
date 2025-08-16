`timescale 1ns / 1ps

module symbol_mapper #(
    parameter PHASE_WIDTH = 8
)(
    input clk,
    input rst,
    input [PHASE_WIDTH-1:0] phase_in,
    input valid_in,
    output reg [1:0] symbol_out,
    output reg valid_out
);

    // QPSK constellation mapping
    // Phase ranges (8-bit): 0-63 (0°-90°), 64-127 (90°-180°), 
    //                      128-191 (180°-270°), 192-255 (270°-360°)
    
    always @(posedge clk) begin
        if (rst) begin
            symbol_out <= 2'b00;
            valid_out <= 0;
        end else begin
            valid_out <= valid_in;
            
            if (valid_in) begin
                // Decision boundaries for QPSK symbols
                case (phase_in[7:6])  // Use top 2 bits for quadrant
                    2'b00: symbol_out <= 2'b00;  // 0°-90°   → 00
                    2'b01: symbol_out <= 2'b01;  // 90°-180° → 01
                    2'b10: symbol_out <= 2'b11;  // 180°-270°→ 11
                    2'b11: symbol_out <= 2'b10;  // 270°-360°→ 10
                endcase
            end
        end
    end
endmodule