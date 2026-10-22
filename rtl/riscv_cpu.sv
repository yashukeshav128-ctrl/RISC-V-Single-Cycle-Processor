`timescale 1ns/1ps

module riscv_cpu(
    input  logic        clk,
    input  logic        reset,
    output logic [31:0] pc_out,
    output logic [31:0] instruction_out,
    output logic        illegal_instruction
);

    // --------------------------------------------------
    // ALU operation codes
    // --------------------------------------------------
    localparam ALU_ADD  = 4'd0;
    localparam ALU_SUB  = 4'd1;
    localparam ALU_AND  = 4'd2;
    localparam ALU_OR   = 4'd3;
    localparam ALU_XOR  = 4'd4;
    localparam ALU_SLL  = 4'd5;
    localparam ALU_SRL  = 4'd6;
    localparam ALU_SRA  = 4'd7;
    localparam ALU_SLT  = 4'd8;
    localparam ALU_SLTU = 4'd9;

    // --------------------------------------------------
    // CPU internal signals
    // --------------------------------------------------
    logic [31:0] pc;
    logic [31:0] next_pc;
    logic [31:0] instruction;
    logic [31:0] imm;

    logic [6:0] opcode;
    logic [6:0] funct7;
    logic [4:0] rd;
    logic [4:0] rs1;
    logic [4:0] rs2;
    logic [2:0] funct3;

    logic valid_instruction;
    logic reg_write;
    logic mem_read;
    logic mem_write;

    logic [31:0] rs1_data;
    logic [31:0] rs2_data;

    logic [31:0] alu_a;
    logic [31:0] alu_b;
    logic [31:0] alu_result;
    logic [3:0]  alu_control;

    logic [31:0] mem_data;
    logic [31:0] writeback_data;
    logic [31:0] alu_writeback;

    logic alu_zero;
    logic alu_less_signed;
    logic alu_less_unsigned;

    logic branch_taken;

    logic [31:0] pc_plus4;
    logic [31:0] jalr_target;

    // --------------------------------------------------
    // Program counter
    // --------------------------------------------------
    program_counter u_pc (
        .clk     (clk),
        .reset   (reset),
        .next_pc (next_pc),
        .pc      (pc)
    );

    // --------------------------------------------------
    // Instruction memory
    // --------------------------------------------------
    instruction_memory u_imem (
        .address     (pc),
        .instruction (instruction)
    );

    // --------------------------------------------------
    // Instruction decoder
    // --------------------------------------------------
    instruction_decoder u_decoder (
        .instruction       (instruction),
        .opcode            (opcode),
        .rd                (rd),
        .rs1               (rs1),
        .rs2               (rs2),
        .funct3            (funct3),
        .funct7            (funct7),
        .valid_instruction (valid_instruction)
    );

    // --------------------------------------------------
    // Immediate generator
    // --------------------------------------------------
    immediate_generator u_imm (
        .instruction (instruction),
        .immediate   (imm)
    );

    // --------------------------------------------------
    // Register file
    // --------------------------------------------------
    register_file u_regfile (
        .clk        (clk),
        .reset      (reset),
        .rs1        (rs1),
        .rs2        (rs2),
        .rd         (rd),
        .write_data (writeback_data),
        .reg_write  (reg_write),
        .read_data1 (rs1_data),
        .read_data2 (rs2_data)
    );

    // --------------------------------------------------
    // Arithmetic logic unit
    // --------------------------------------------------
    alu u_alu (
        .a             (alu_a),
        .b             (alu_b),
        .alu_control   (alu_control),
        .result        (alu_result),
        .zero          (alu_zero),
        .less_signed   (alu_less_signed),
        .less_unsigned (alu_less_unsigned)
    );

    // --------------------------------------------------
    // Data memory
    // --------------------------------------------------
    data_memory u_dmem (
        .clk        (clk),
        .reset      (reset),
        .mem_read   (mem_read),
        .mem_write  (mem_write),
        .funct3     (funct3),
        .address    (alu_result),
        .write_data (rs2_data),
        .read_data  (mem_data)
    );

    // --------------------------------------------------
    // Combinational control and ALU input selection
    // --------------------------------------------------
    always @(*) begin

        pc_plus4 = pc + 32'd4;

        alu_a = rs1_data;
        alu_b = rs2_data;
        alu_control = ALU_ADD;

        reg_write = 1'b0;
        mem_read  = 1'b0;
        mem_write = 1'b0;

        branch_taken = 1'b0;

        next_pc = pc_plus4;
        jalr_target = 32'd0;

        illegal_instruction = !valid_instruction;

        case (opcode)

            // ------------------------------------------
            // R-type arithmetic and logical instructions
            // ------------------------------------------
            7'b0110011: begin
                reg_write = valid_instruction;

                case (funct3)
                    3'b000:
                        alu_control =
                            (funct7 == 7'b0100000)
                            ? ALU_SUB : ALU_ADD;

                    3'b001: alu_control = ALU_SLL;
                    3'b010: alu_control = ALU_SLT;
                    3'b011: alu_control = ALU_SLTU;
                    3'b100: alu_control = ALU_XOR;

                    3'b101:
                        alu_control =
                            (funct7 == 7'b0100000)
                            ? ALU_SRA : ALU_SRL;

                    3'b110: alu_control = ALU_OR;
                    3'b111: alu_control = ALU_AND;

                    default: alu_control = ALU_ADD;
                endcase
            end

            // ------------------------------------------
            // I-type ALU instructions
            // ------------------------------------------
            7'b0010011: begin
                reg_write = valid_instruction;
                alu_b = imm;

                case (funct3)
                    3'b000: alu_control = ALU_ADD;
                    3'b010: alu_control = ALU_SLT;
                    3'b011: alu_control = ALU_SLTU;
                    3'b100: alu_control = ALU_XOR;
                    3'b110: alu_control = ALU_OR;
                    3'b111: alu_control = ALU_AND;
                    3'b001: alu_control = ALU_SLL;

                    3'b101:
                        alu_control =
                            (funct7 == 7'b0100000)
                            ? ALU_SRA : ALU_SRL;

                    default: alu_control = ALU_ADD;
                endcase
            end

            // ------------------------------------------
            // Load instructions: LB, LH, LW, LBU, LHU
            // ------------------------------------------
            7'b0000011: begin
                alu_b = imm;
                alu_control = ALU_ADD;

                mem_read  = valid_instruction;
                reg_write = valid_instruction;
            end

            // ------------------------------------------
            // Store instructions: SB, SH, SW
            // ------------------------------------------
            7'b0100011: begin
                alu_b = imm;
                alu_control = ALU_ADD;

                mem_write = valid_instruction;
            end

            // ------------------------------------------
            // Conditional branches
            // ------------------------------------------
            7'b1100011: begin
                alu_control = ALU_SUB;

                case (funct3)
                    3'b000:
                        branch_taken = (rs1_data == rs2_data);

                    3'b001:
                        branch_taken = (rs1_data != rs2_data);

                    3'b100:
                        branch_taken =
                            ($signed(rs1_data) < $signed(rs2_data));

                    3'b101:
                        branch_taken =
                            ($signed(rs1_data) >= $signed(rs2_data));

                    3'b110:
                        branch_taken = (rs1_data < rs2_data);

                    3'b111:
                        branch_taken = (rs1_data >= rs2_data);

                    default:
                        branch_taken = 1'b0;
                endcase

                if (valid_instruction && branch_taken)
                    next_pc = pc + imm;
            end

            // ------------------------------------------
            // JAL
            // ------------------------------------------
            7'b1101111: begin
                reg_write = valid_instruction;
                next_pc = pc + imm;
            end

            // ------------------------------------------
            // JALR
            // ------------------------------------------
            7'b1100111: begin
                reg_write = valid_instruction;

                jalr_target = (rs1_data + imm) & 32'hFFFFFFFE;
                next_pc = jalr_target;
            end

            // ------------------------------------------
            // LUI
            // ------------------------------------------
            7'b0110111: begin
                reg_write = valid_instruction;
            end

            // ------------------------------------------
            // AUIPC
            // ------------------------------------------
            7'b0010111: begin
                reg_write = valid_instruction;
            end

            // ------------------------------------------
            // FENCE: simplified educational implementation
            // ------------------------------------------
            7'b0001111: begin
                reg_write = 1'b0;
            end

            // ------------------------------------------
            // ECALL / EBREAK: no privileged environment
            // ------------------------------------------
            7'b1110011: begin
                reg_write = 1'b0;
            end

            default: begin
                reg_write = 1'b0;
                mem_read  = 1'b0;
                mem_write = 1'b0;
            end

        endcase

        // Suppress side effects for invalid instructions.
        if (!valid_instruction) begin
            reg_write = 1'b0;
            mem_read  = 1'b0;
            mem_write = 1'b0;
            next_pc   = pc_plus4;
        end
    end

    // --------------------------------------------------
    // ALU and non-load write-back value selection
    // --------------------------------------------------
    always @(*) begin

        case (opcode)

            // JAL and JALR write the return address.
            7'b1101111,
            7'b1100111:
                alu_writeback = pc_plus4;

            // LUI writes the upper immediate.
            7'b0110111:
                alu_writeback = imm;

            // AUIPC writes PC + immediate.
            7'b0010111:
                alu_writeback = pc + imm;

            // Other instructions use the ALU result.
            default:
                alu_writeback = alu_result;

        endcase
    end

    // --------------------------------------------------
    // Final register write-back selection
    // --------------------------------------------------
    always @(*) begin

        if (opcode == 7'b0000011)
            writeback_data = mem_data;
        else
            writeback_data = alu_writeback;

    end

    // --------------------------------------------------
    // External outputs
    // --------------------------------------------------
    assign pc_out = pc;
    assign instruction_out = instruction;

endmodule
