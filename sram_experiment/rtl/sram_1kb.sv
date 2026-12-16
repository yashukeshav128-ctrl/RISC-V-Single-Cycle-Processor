`timescale 1ns/1ps

module sram_1kb (
    input  logic        clk,
    input  logic        enable,
    input  logic        write_enable,
    input  logic [9:0]  address,
    input  logic [7:0]  write_data,
    output logic [7:0]  read_data
);

    // 1 KB SRAM: 1024 words x 8 bits
    logic [7:0] memory [0:1023];

    // Synchronous read and write
    always_ff @(posedge clk) begin

        if (enable) begin

            if (write_enable) begin
                memory[address] <= write_data;
            end
            else begin
                read_data <= memory[address];
            end

        end

    end

endmodule
