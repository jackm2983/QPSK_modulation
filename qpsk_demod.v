`timescale 1ns / 1ps

module qpsk_demod #(
    parameter SAMPLE_WIDTH = 16,
    parameter PHASE_WIDTH = 8,
    parameter CLK_FREQ = 100_000_000,
    parameter BAUD_RATE = 115200
)(
    input clk,
    input rst,
    
    // Control signals
    input start,
    output reg done,
    
    // UART Output
    output uart_tx,
    
    // Status/Debug outputs
    output [7:0] current_phase,
    output [1:0] current_symbol,
    output sample_valid,
    output [15:0] sample_count
);

    // Internal signals
    wire signed [SAMPLE_WIDTH-1:0] i_sample, q_sample;
    wire sample_loader_valid, sample_loader_eof;
    wire [PHASE_WIDTH-1:0] detected_phase;
    wire phase_valid;
    wire [1:0] decoded_symbol;
    wire symbol_valid;
    
    // UART signals
    reg [7:0] uart_data;
    reg uart_start;
    wire uart_busy;
    reg [1:0] symbol_buffer;
    reg buffer_full;
    
    // Sample counter
    reg [15:0] sample_counter;
    
    // Module instantiations
    iq_sample_loader #(
        .SAMPLE_WIDTH(SAMPLE_WIDTH),
        .MEM_DEPTH(512)
    ) sample_loader (
        .clk(clk),
        .rst(rst),
        .ready(start && !sample_loader_eof),
        .i_sample(i_sample),
        .q_sample(q_sample),
        .sample_valid(sample_loader_valid),
        .eof(sample_loader_eof)
    );
    
    phase_detector #(
        .INPUT_WIDTH(SAMPLE_WIDTH),
        .PHASE_WIDTH(PHASE_WIDTH)
    ) phase_det (
        .clk(clk),
        .rst(rst),
        .i_in(i_sample),
        .q_in(q_sample),
        .valid_in(sample_loader_valid),
        .phase_out(detected_phase),
        .valid_out(phase_valid)
    );
    
    symbol_mapper #(
        .PHASE_WIDTH(PHASE_WIDTH)
    ) sym_mapper (
        .clk(clk),
        .rst(rst),
        .phase_in(detected_phase),
        .valid_in(phase_valid),
        .symbol_out(decoded_symbol),
        .valid_out(symbol_valid)
    );
    
    uart_tx #(
        .CLK_FREQ(CLK_FREQ),
        .BAUD_RATE(BAUD_RATE)
    ) uart (
        .clk(clk),
        .rst(rst),
        .data(uart_data),
        .start(uart_start),
        .tx(uart_tx),
        .busy(uart_busy)
    );
    
    // Symbol buffering and UART transmission
    always @(posedge clk) begin
        if (rst) begin
            symbol_buffer <= 2'b00;
            buffer_full <= 1'b0;
            uart_start <= 1'b0;
            uart_data <= 8'h00;
            sample_counter <= 16'h0000;
            done <= 1'b0;
        end else begin
            uart_start <= 1'b0;  // Default
            
            // Count samples
            if (sample_loader_valid) begin
                sample_counter <= sample_counter + 1;
            end
            
            // Buffer symbols and transmit via UART
            if (symbol_valid && !uart_busy) begin
                if (!buffer_full) begin
                    symbol_buffer <= decoded_symbol;
                    buffer_full <= 1'b1;
                end else begin
                    // Combine 4 symbols into one byte for transmission
                    uart_data <= {symbol_buffer, decoded_symbol, 4'b0000};
                    uart_start <= 1'b1;
                    buffer_full <= 1'b0;
                end
            end
            
            // Set done when EOF reached
            if (sample_loader_eof) begin
                done <= 1'b1;
            end
        end
    end
    
    // Debug output assignments
    assign current_phase = detected_phase;
    assign current_symbol = decoded_symbol;
    assign sample_valid = sample_loader_valid;
    assign sample_count = sample_counter;
    
endmodule