`timescale 1ns / 1ps

module iq_sample_loader #(
    parameter SAMPLE_WIDTH = 16,
    parameter MEM_DEPTH = 1024,
    parameter MEM_FILE = "iq_samples.mem"
)(
    input clk,
    input rst,
    input ready,
    output reg signed [SAMPLE_WIDTH-1:0] i_sample,
    output reg signed [SAMPLE_WIDTH-1:0] q_sample,
    output reg sample_valid,
    output reg eof
);

    // Memory to store I/Q samples
    reg [SAMPLE_WIDTH-1:0] sample_mem [0:MEM_DEPTH*2-1];
    reg [$clog2(MEM_DEPTH*2)-1:0] mem_addr;
    reg [1:0] state;
    
    // State machine states
    localparam IDLE = 2'b00;
    localparam LOAD_I = 2'b01;
    localparam LOAD_Q = 2'b10;
    localparam DONE = 2'b11;
    
    // Load memory file during initialization
    initial begin
        $readmemh(MEM_FILE, sample_mem);
    end
    
    always @(posedge clk) begin
        if (rst) begin
            mem_addr <= 0;
            state <= IDLE;
            sample_valid <= 0;
            eof <= 0;
            i_sample <= 0;
            q_sample <= 0;
        end else begin
            case (state)
                IDLE: begin
                    if (ready && mem_addr < MEM_DEPTH*2-1) begin
                        state <= LOAD_I;
                    end else if (mem_addr >= MEM_DEPTH*2-1) begin
                        state <= DONE;
                        eof <= 1;
                    end
                end
                
                LOAD_I: begin
                    i_sample <= $signed(sample_mem[mem_addr]);
                    mem_addr <= mem_addr + 1;
                    state <= LOAD_Q;
                end
                
                LOAD_Q: begin
                    q_sample <= $signed(sample_mem[mem_addr]);
                    mem_addr <= mem_addr + 1;
                    sample_valid <= 1;
                    state <= IDLE;
                end
                
                DONE: begin
                    sample_valid <= 0;
                end
            endcase
        end
    end
endmodule
