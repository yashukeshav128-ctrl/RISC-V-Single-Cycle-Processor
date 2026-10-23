`timescale 1ns/1ps
module riscv_cpu(
    input logic clk, reset,
    output logic [31:0] pc_out,
    output logic [31:0] instruction_out,
    output logic illegal_instruction
);
    localparam ALU_ADD=4'd0, ALU_SUB=4'd1, ALU_AND=4'd2, ALU_OR=4'd3,
               ALU_XOR=4'd4, ALU_SLL=4'd5, ALU_SRL=4'd6, ALU_SRA=4'd7,
               ALU_SLT=4'd8, ALU_SLTU=4'd9;
    logic [31:0] pc, next_pc, instruction, imm, rs1_data, rs2_data;
    logic [6:0] opcode, funct7;
    logic [4:0] rd, rs1, rs2;
    logic [2:0] funct3;
    logic valid_instruction, reg_write, mem_read, mem_write;
    logic [31:0] alu_a, alu_b, alu_result, mem_data, writeback_data;
    logic [3:0] alu_control;
    logic alu_zero, alu_less_signed, alu_less_unsigned;
    logic branch_taken;
    logic [31:0] pc_plus4, jalr_target;

    program_counter u_pc(.clk(clk),.reset(reset),.next_pc(next_pc),.pc(pc));
    instruction_memory u_imem(.address(pc),.instruction(instruction));
    instruction_decoder u_decoder(.instruction(instruction),.opcode(opcode),.rd(rd),.rs1(rs1),.rs2(rs2),.funct3(funct3),.funct7(funct7),.valid_instruction(valid_instruction));
    immediate_generator u_imm(.instruction(instruction),.immediate(imm));
    register_file u_regfile(.clk(clk),.reset(reset),.rs1(rs1),.rs2(rs2),.rd(rd),.write_data(writeback_data),.reg_write(reg_write),.read_data1(rs1_data),.read_data2(rs2_data));
    alu u_alu(.a(alu_a),.b(alu_b),.alu_control(alu_control),.result(alu_result),.zero(alu_zero),.less_signed(alu_less_signed),.less_unsigned(alu_less_unsigned));
    data_memory u_dmem(.clk(clk),.reset(reset),.mem_read(mem_read),.mem_write(mem_write),.funct3(funct3),.address(alu_result),.write_data(rs2_data),.read_data(mem_data));

    always @(*) begin
        pc_plus4 = pc + 32'd4;
        alu_a = rs1_data;
        alu_b = rs2_data;
        alu_control = ALU_ADD;
        reg_write = 1'b0;
        mem_read = 1'b0;
        mem_write = 1'b0;
        branch_taken = 1'b0;
        writeback_data = alu_result;
        next_pc = pc_plus4;
        jalr_target = 32'd0;
        illegal_instruction = !valid_instruction;

        case (opcode)
            7'b0110011: begin // R-type
                reg_write = valid_instruction;
                case (funct3)
                    3'b000: alu_control = (funct7==7'b0100000) ? ALU_SUB : ALU_ADD;
                    3'b001: alu_control = ALU_SLL;
                    3'b010: alu_control = ALU_SLT;
                    3'b011: alu_control = ALU_SLTU;
                    3'b100: alu_control = ALU_XOR;
                    3'b101: alu_control = (funct7==7'b0100000) ? ALU_SRA : ALU_SRL;
                    3'b110: alu_control = ALU_OR;
                    3'b111: alu_control = ALU_AND;
                    default: alu_control = ALU_ADD;
                endcase
            end
            7'b0010011: begin // I-type ALU
                reg_write = valid_instruction;
                alu_b = imm;
                case (funct3)
                    3'b000: alu_control=ALU_ADD;
                    3'b010: alu_control=ALU_SLT;
                    3'b011: alu_control=ALU_SLTU;
                    3'b100: alu_control=ALU_XOR;
                    3'b110: alu_control=ALU_OR;
                    3'b111: alu_control=ALU_AND;
                    3'b001: alu_control=ALU_SLL;
                    3'b101: alu_control=(funct7==7'b0100000) ? ALU_SRA : ALU_SRL;
                    default: alu_control=ALU_ADD;
                endcase
            end
            7'b0000011: begin // Loads
                alu_b = imm;
                alu_control = ALU_ADD;
                mem_read = valid_instruction;
                reg_write = valid_instruction;
                writeback_data = mem_data;
            end
            7'b0100011: begin // Stores
                alu_b = imm;
                alu_control = ALU_ADD;
                mem_write = valid_instruction;
            end
            7'b1100011: begin // Branches
                alu_control = ALU_SUB;
                case (funct3)
                    3'b000: branch_taken = (rs1_data == rs2_data); // BEQ
                    3'b001: branch_taken = (rs1_data != rs2_data); // BNE
                    3'b100: branch_taken = ($signed(rs1_data) < $signed(rs2_data));
                    3'b101: branch_taken = ($signed(rs1_data) >= $signed(rs2_data));
                    3'b110: branch_taken = (rs1_data < rs2_data);
                    3'b111: branch_taken = (rs1_data >= rs2_data);
                    default: branch_taken = 1'b0;
                endcase
                if (valid_instruction && branch_taken) next_pc = pc + imm;
            end
            7'b1101111: begin // JAL
                reg_write = valid_instruction;
                writeback_data = pc_plus4;
                next_pc = pc + imm;
            end
            7'b1100111: begin // JALR
                reg_write = valid_instruction;
                writeback_data = pc_plus4;
                jalr_target = (rs1_data + imm) & 32'hFFFFFFFE;
                next_pc = jalr_target;
            end
            7'b0110111: begin // LUI
                reg_write = valid_instruction;
                writeback_data = imm;
            end
            7'b0010111: begin // AUIPC
                reg_write = valid_instruction;
                writeback_data = pc + imm;
            end
            7'b0001111: begin // FENCE: no-op for this single-hart educational model
                reg_write=1'b0;
            end
            7'b1110011: begin // ECALL/EBREAK: recognized; no privileged environment implemented
                reg_write=1'b0;
            end
            default: begin
                reg_write=1'b0;
                mem_read=1'b0;
                mem_write=1'b0;
            end
        endcase
        if (!valid_instruction) begin
            reg_write=1'b0;
            mem_read=1'b0;
            mem_write=1'b0;
            next_pc=pc_plus4;
        end
    end
    assign pc_out = pc;
    assign instruction_out = instruction;
endmodule
