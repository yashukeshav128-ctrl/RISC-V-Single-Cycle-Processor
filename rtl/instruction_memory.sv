`timescale 1ns/1ps
module instruction_memory(input logic [31:0] address, output logic [31:0] instruction);
    logic [31:0] memory [0:255];
    integer i;
    initial begin
        for (i=0;i<256;i=i+1) memory[i]=32'h00000013; // ADDI x0,x0,0 (NOP)
        // Program loaded by the testbench through hierarchical memory writes.
    end
    always_comb begin
        if (address[1:0]!=0 || address[31:10]!=0) instruction=32'h00000013;
        else instruction=memory[address[9:2]];
    end
endmodule
