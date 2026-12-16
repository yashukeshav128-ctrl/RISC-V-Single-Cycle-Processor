`timescale 1ns/1ps
module immediate_generator(
    input logic [31:0] instruction,
    output logic [31:0] immediate
);
    logic [6:0] opcode;
    logic [2:0] funct3;
    always_comb begin
        opcode = instruction[6:0];
        funct3 = instruction[14:12];
        case (opcode)
            7'b0010011: begin
                if (funct3==3'b001 || funct3==3'b101)
                    immediate = {27'd0, instruction[24:20]};
                else immediate = {{20{instruction[31]}}, instruction[31:20]};
            end
            7'b0000011, 7'b1100111: immediate = {{20{instruction[31]}}, instruction[31:20]};
            7'b0100011: immediate = {{20{instruction[31]}}, instruction[31:25], instruction[11:7]};
            7'b1100011: immediate = {{19{instruction[31]}}, instruction[31], instruction[7], instruction[30:25], instruction[11:8], 1'b0};
            7'b1101111: immediate = {{11{instruction[31]}}, instruction[31], instruction[19:12], instruction[20], instruction[30:21], 1'b0};
            7'b0110111, 7'b0010111: immediate = {instruction[31:12], 12'd0};
            default: immediate = 32'd0;
        endcase
    end
endmodule
