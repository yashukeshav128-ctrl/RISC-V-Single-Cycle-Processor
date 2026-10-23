module immediate_generator (
    input  logic [31:0] instruction,
    output logic [31:0] immediate
);
    always @(*) begin
        case (instruction[6:0])
            // I-type: ADDI, LW, and JALR
            7'b0010011,
            7'b0000011,
            7'b1100111: begin
                // Shift-immediate instructions use a zero-extended 5-bit shamt.
                if (instruction[6:0] == 7'b0010011 &&
                    (instruction[14:12] == 3'b001 ||
                     instruction[14:12] == 3'b101))
                    immediate = {27'b0, instruction[24:20]};
                else
                    immediate = {{20{instruction[31]}}, instruction[31:20]};
            end

            // S-type: SW
            7'b0100011:
                immediate = {{20{instruction[31]}}, instruction[31:25], instruction[11:7]};

            // B-type: BEQ, BNE, BLT, BGE
            7'b1100011:
                immediate = {{19{instruction[31]}}, instruction[31], instruction[7],
                             instruction[30:25], instruction[11:8], 1'b0};

            // J-type: JAL
            7'b1101111:
                immediate = {{11{instruction[31]}}, instruction[31], instruction[19:12],
                             instruction[20], instruction[30:21], 1'b0};

            default: immediate = 32'b0;
        endcase
    end
endmodule
