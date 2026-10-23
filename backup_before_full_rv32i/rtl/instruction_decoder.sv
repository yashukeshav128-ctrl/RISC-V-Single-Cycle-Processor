module instruction_decoder (
    input  logic [31:0] instruction,
    output logic [4:0] rs1,
    output logic [4:0] rs2,
    output logic [4:0] rd,
    output logic [2:0] alu_ctrl,
    output logic reg_write,
    output logic alu_src,
    output logic mem_read,
    output logic mem_write,
    output logic mem_to_reg,
    output logic branch,
    output logic [2:0] branch_type,
    output logic jump,
    output logic jalr,
    output logic illegal_instr
);
    logic [6:0] opcode;
    logic [2:0] funct3;
    logic [6:0] funct7;

    always_comb begin
        opcode = instruction[6:0];
        rd = instruction[11:7];
        funct3 = instruction[14:12];
        rs1 = instruction[19:15];
        rs2 = instruction[24:20];
        funct7 = instruction[31:25];

        alu_ctrl = 3'b000;
        reg_write = 1'b0;
        alu_src = 1'b0;
        mem_read = 1'b0;
        mem_write = 1'b0;
        mem_to_reg = 1'b0;
        branch = 1'b0;
        branch_type = 3'b000;
        jump = 1'b0;
        jalr = 1'b0;
        illegal_instr = 1'b1;

        case (opcode)
            // R-type arithmetic, logical, and shift instructions
            7'b0110011: begin
                case ({funct7, funct3})
                    {7'b0000000, 3'b000}: begin // ADD
                        alu_ctrl = 3'b000; reg_write = 1'b1; illegal_instr = 1'b0;
                    end
                    {7'b0100000, 3'b000}: begin // SUB
                        alu_ctrl = 3'b001; reg_write = 1'b1; illegal_instr = 1'b0;
                    end
                    {7'b0000000, 3'b111}: begin // AND
                        alu_ctrl = 3'b010; reg_write = 1'b1; illegal_instr = 1'b0;
                    end
                    {7'b0000000, 3'b110}: begin // OR
                        alu_ctrl = 3'b011; reg_write = 1'b1; illegal_instr = 1'b0;
                    end
                    {7'b0000000, 3'b100}: begin // XOR
                        alu_ctrl = 3'b100; reg_write = 1'b1; illegal_instr = 1'b0;
                    end
                    {7'b0000000, 3'b001}: begin // SLL
                        alu_ctrl = 3'b101; reg_write = 1'b1; illegal_instr = 1'b0;
                    end
                    {7'b0000000, 3'b101}: begin // SRL
                        alu_ctrl = 3'b110; reg_write = 1'b1; illegal_instr = 1'b0;
                    end
                    {7'b0100000, 3'b101}: begin // SRA
                        alu_ctrl = 3'b111; reg_write = 1'b1; illegal_instr = 1'b0;
                    end
                    default: illegal_instr = 1'b1;
                endcase
            end

            // I-type arithmetic and immediate shifts
            7'b0010011: begin
                case (funct3)
                    3'b000: begin // ADDI
                        alu_ctrl = 3'b000; reg_write = 1'b1; alu_src = 1'b1; illegal_instr = 1'b0;
                    end
                    3'b001: begin // SLLI: upper immediate bits must be zero
                        if (funct7 == 7'b0000000) begin
                            alu_ctrl = 3'b101; reg_write = 1'b1; alu_src = 1'b1; illegal_instr = 1'b0;
                        end
                    end
                    3'b101: begin
                        if (funct7 == 7'b0000000) begin // SRLI
                            alu_ctrl = 3'b110; reg_write = 1'b1; alu_src = 1'b1; illegal_instr = 1'b0;
                        end else if (funct7 == 7'b0100000) begin // SRAI
                            alu_ctrl = 3'b111; reg_write = 1'b1; alu_src = 1'b1; illegal_instr = 1'b0;
                        end
                    end
                    default: illegal_instr = 1'b1;
                endcase
            end

            // LW
            7'b0000011: begin
                if (funct3 == 3'b010) begin
                    reg_write = 1'b1; alu_src = 1'b1; mem_read = 1'b1;
                    mem_to_reg = 1'b1; illegal_instr = 1'b0;
                end
            end

            // SW
            7'b0100011: begin
                if (funct3 == 3'b010) begin
                    alu_src = 1'b1; mem_write = 1'b1; illegal_instr = 1'b0;
                end
            end

            // Conditional branches: BEQ, BNE, BLT, BGE
            7'b1100011: begin
                case (funct3)
                    3'b000: begin branch = 1'b1; branch_type = 3'b000; illegal_instr = 1'b0; end
                    3'b001: begin branch = 1'b1; branch_type = 3'b001; illegal_instr = 1'b0; end
                    3'b100: begin branch = 1'b1; branch_type = 3'b100; illegal_instr = 1'b0; end
                    3'b101: begin branch = 1'b1; branch_type = 3'b101; illegal_instr = 1'b0; end
                    default: illegal_instr = 1'b1;
                endcase
            end

            // JAL
            7'b1101111: begin
                jump = 1'b1; reg_write = 1'b1; illegal_instr = 1'b0;
            end

            // JALR (only funct3=000 is valid)
            7'b1100111: begin
                if (funct3 == 3'b000) begin
                    jalr = 1'b1; reg_write = 1'b1; alu_src = 1'b1; illegal_instr = 1'b0;
                end
            end

            default: illegal_instr = 1'b1;
        endcase
    end
endmodule
