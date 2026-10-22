`timescale 1ns/1ps
module instruction_decoder(
    input logic [31:0] instruction,
    output logic [6:0] opcode,
    output logic [4:0] rd, rs1, rs2,
    output logic [2:0] funct3,
    output logic [6:0] funct7,
    output logic valid_instruction
);
    always_comb begin
        opcode = instruction[6:0];
        rd = instruction[11:7];
        funct3 = instruction[14:12];
        rs1 = instruction[19:15];
        rs2 = instruction[24:20];
        funct7 = instruction[31:25];
        valid_instruction = 1'b1;
        case (opcode)
            7'b0110011: begin
                case (funct3)
                    3'b000: valid_instruction = (funct7==7'b0000000 || funct7==7'b0100000);
                    3'b001,3'b010,3'b011,3'b100,3'b110,3'b111: valid_instruction = (funct7==7'b0000000);
                    3'b101: valid_instruction = (funct7==7'b0000000 || funct7==7'b0100000);
                    default: valid_instruction = 1'b0;
                endcase
            end
            7'b0010011: begin
                case (funct3)
                    3'b001: valid_instruction = (funct7==7'b0000000);
                    3'b101: valid_instruction = (funct7==7'b0000000 || funct7==7'b0100000);
                    default: valid_instruction = 1'b1;
                endcase
            end
            7'b0000011: valid_instruction = (funct3==3'b000 || funct3==3'b001 || funct3==3'b010 || funct3==3'b100 || funct3==3'b101);
            7'b0100011: valid_instruction = (funct3==3'b000 || funct3==3'b001 || funct3==3'b010);
            7'b1100011: valid_instruction = (funct3==3'b000 || funct3==3'b001 || funct3==3'b100 || funct3==3'b101 || funct3==3'b110 || funct3==3'b111);
            7'b1101111,7'b1100111,7'b0110111,7'b0010111: valid_instruction = (opcode!=7'b1100111 || funct3==3'b000);
            7'b0001111: valid_instruction = 1'b1; // FENCE treated as no-op in this educational core
            7'b1110011: valid_instruction = (instruction==32'h00000073 || instruction==32'h00100073); // ECALL/EBREAK
            default: valid_instruction = 1'b0;
        endcase
    end
endmodule
