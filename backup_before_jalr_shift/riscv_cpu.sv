module riscv_cpu (
    input logic clk,
    input logic reset
);

    logic [31:0] pc, next_pc, instruction;
    logic [4:0] rs1, rs2, rd;
    logic [2:0] alu_ctrl, branch_type;

    logic reg_write, alu_src;
    logic mem_read, mem_write, mem_to_reg;
    logic branch, jump, illegal_instr;

    logic [31:0] read_data1, read_data2, write_data;
    logic [31:0] immediate;
    logic [31:0] alu_operand_b, alu_result;
    logic [31:0] memory_address, memory_read_data;

    logic branch_taken;
    logic operands_equal, operands_not_equal;
    logic signed_less_than, signed_greater_equal;

    assign operands_equal = (read_data1 == read_data2);
    assign operands_not_equal = (read_data1 != read_data2);

    assign signed_less_than =
        ($signed(read_data1) < $signed(read_data2));

    assign signed_greater_equal =
        ($signed(read_data1) >= $signed(read_data2));

    always_comb begin
        branch_taken = 1'b0;

        if (branch && !illegal_instr) begin
            case (branch_type)
                3'b000: branch_taken = operands_equal;
                3'b001: branch_taken = operands_not_equal;
                3'b100: branch_taken = signed_less_than;
                3'b101: branch_taken = signed_greater_equal;
                default: branch_taken = 1'b0;
            endcase
        end
    end

    // JAL saves PC+4 and jumps to PC+immediate.
    // Branches jump only when their conditions are true.
    always_comb begin
        if (jump && !illegal_instr)
            next_pc = pc + immediate;
        else if (branch_taken)
            next_pc = pc + immediate;
        else
            next_pc = pc + 32'd4;
    end

    program_counter pc_unit (
        .clk(clk),
        .reset(reset),
        .pc_enable(1'b1),
        .next_pc(next_pc),
        .pc(pc)
    );

    instruction_memory instruction_memory_unit (
        .pc(pc),
        .instruction(instruction)
    );

    instruction_decoder decoder_unit (
        .instruction(instruction),
        .rs1(rs1),
        .rs2(rs2),
        .rd(rd),
        .alu_ctrl(alu_ctrl),
        .reg_write(reg_write),
        .alu_src(alu_src),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .mem_to_reg(mem_to_reg),
        .branch(branch),
        .branch_type(branch_type),
        .jump(jump),
        .illegal_instr(illegal_instr)
    );

    register_file register_file_unit (
        .clk(clk),
        .rst(reset),
        .write_enable(reg_write && !illegal_instr),
        .read_addr1(rs1),
        .read_addr2(rs2),
        .write_addr(rd),
        .write_data(write_data),
        .read_data1(read_data1),
        .read_data2(read_data2)
    );

    immediate_generator immediate_generator_unit (
        .instruction(instruction),
        .immediate(immediate)
    );

    assign alu_operand_b = alu_src ? immediate : read_data2;

    alu alu_unit (
        .a(read_data1),
        .b(alu_operand_b),
        .alu_ctrl(alu_ctrl),
        .result(alu_result)
    );

    assign memory_address = alu_result;

    data_memory data_memory_unit (
        .clk(clk),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .address(memory_address),
        .write_data(read_data2),
        .read_data(memory_read_data)
    );

    // JAL writes PC+4; LW writes memory data;
    // other supported arithmetic instructions write ALU output.
    always_comb begin
        if (jump && !illegal_instr)
            write_data = pc + 32'd4;
        else if (mem_to_reg)
            write_data = memory_read_data;
        else
            write_data = alu_result;
    end

endmodule
