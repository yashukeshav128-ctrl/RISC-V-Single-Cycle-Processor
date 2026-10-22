`timescale 1ns/1ps

module riscv_branch_tb;

    logic clk = 0;
    logic reset = 1;

    logic [31:0] pc;
    logic [31:0] instruction;
    logic illegal_instruction;

    integer i;

    riscv_cpu dut (
        .clk(clk),
        .reset(reset),
        .pc_out(pc),
        .instruction_out(instruction),
        .illegal_instruction(illegal_instruction)
    );

    always #5 clk = ~clk;

    // Encode B-type branch instruction.
function automatic [31:0] encode_branch(
input logic [2:0] funct3,
input logic [4:0] rs1,
input logic [4:0] rs2,
input integer offset
);
logic [12:0] imm;
begin
imm = offset;
encode_branch = {
imm[12],
imm[10:5],
rs2,
rs1,
funct3,
imm[4:1],
imm[11],
7'b1100011
};
end
endfunction


    // Encode ADDI instruction.
    function automatic [31:0] encode_addi(
        input logic [4:0] rd,
        input logic [4:0] rs1,
        input integer value
    );
        logic [11:0] imm;
        begin
            imm = value;
            encode_addi = {
                imm,
                rs1,
                3'b000,
                rd,
                7'b0010011
            };
        end
    endfunction

    // Encode JAL instruction.
    function automatic [31:0] encode_jal(
        input logic [4:0] rd,
        input integer offset
    );
        logic [20:0] imm;
        begin
            imm = offset;
            encode_jal = {
                imm[20],
                imm[10:1],
                imm[11],
                imm[19:12],
                rd,
                7'b1101111
            };
        end
    endfunction

    task automatic check_reg(
        input integer regnum,
        input logic [31:0] expected,
        input string test_name
    );
        logic [31:0] actual;
        begin
            actual = dut.u_regfile.regs[regnum];

            if (actual !== expected) begin
                $display(
                    "FAIL: %s | x%0d expected=%h actual=%h",
                    test_name, regnum, expected, actual
                );
                $fatal(1, "Branch verification failed");
            end
            else begin
                $display(
                    "PASS: %s | x%0d = %h",
                    test_name, regnum, actual
                );
            end
        end
    endtask

    // Each case uses a branch followed by:
    // - fall-through instruction
    // - JAL to skip the taken-path marker
    // - taken-path marker
    // Both paths then continue at the next case.

    initial begin
        $display("======================================");
        $display("RV32I Branch Instruction Tests");
        $display("======================================");

        for (i = 0; i < 256; i = i + 1)
            dut.u_imem.memory[i] = 32'h00000013; // NOP

        // Register setup:
        // x1 = 5, x2 = 5, x3 = 7, x4 = -1, x5 = 1
        dut.u_imem.memory[0] = encode_addi(1, 0, 5);
        dut.u_imem.memory[1] = encode_addi(2, 0, 5);
        dut.u_imem.memory[2] = encode_addi(3, 0, 7);
        dut.u_imem.memory[3] = encode_addi(4, 0, -1);
        dut.u_imem.memory[4] = encode_addi(5, 0, 1);

        // BEQ taken: x1 == x2; x6 = 10
        dut.u_imem.memory[5] = encode_branch(3'b000, 1, 2, 12);
        dut.u_imem.memory[6] = encode_addi(6, 0, 99);
        dut.u_imem.memory[7] = encode_jal(0, 8);
        dut.u_imem.memory[8] = encode_addi(6, 0, 10);

        // BNE taken: x1 != x3; x7 = 11
        dut.u_imem.memory[9]  = encode_branch(3'b001, 1, 3, 12);
        dut.u_imem.memory[10] = encode_addi(7, 0, 99);
        dut.u_imem.memory[11] = encode_jal(0, 8);
        dut.u_imem.memory[12] = encode_addi(7, 0, 11);

        // BLT signed taken: -1 < 1; x8 = 12
        dut.u_imem.memory[13] = encode_branch(3'b100, 4, 5, 12);
        dut.u_imem.memory[14] = encode_addi(8, 0, 99);
        dut.u_imem.memory[15] = encode_jal(0, 8);
        dut.u_imem.memory[16] = encode_addi(8, 0, 12);

        // BGE signed taken: 7 >= 5; x9 = 13
        dut.u_imem.memory[17] = encode_branch(3'b101, 3, 1, 12);
        dut.u_imem.memory[18] = encode_addi(9, 0, 99);
        dut.u_imem.memory[19] = encode_jal(0, 8);
        dut.u_imem.memory[20] = encode_addi(9, 0, 13);

        // BLTU not taken: unsigned 0xFFFFFFFF < 1 is false; x10 = 14
        dut.u_imem.memory[21] = encode_branch(3'b110, 4, 5, 12);
        dut.u_imem.memory[22] = encode_addi(10, 0, 14);
        dut.u_imem.memory[23] = encode_jal(0, 8);
        dut.u_imem.memory[24] = encode_addi(10, 0, 99);

        // BGEU taken: unsigned 0xFFFFFFFF >= 1; x11 = 15
        dut.u_imem.memory[25] = encode_branch(3'b111, 4, 5, 12);
        dut.u_imem.memory[26] = encode_addi(11, 0, 99);
        dut.u_imem.memory[27] = encode_jal(0, 8);
        dut.u_imem.memory[28] = encode_addi(11, 0, 15);

        // BNE not taken: x1 == x2; x12 = 16
        dut.u_imem.memory[29] = encode_branch(3'b001, 1, 2, 12);
        dut.u_imem.memory[30] = encode_addi(12, 0, 16);
        dut.u_imem.memory[31] = encode_jal(0, 8);
        dut.u_imem.memory[32] = encode_addi(12, 0, 99);

        // BLT not taken: signed 7 < 5 is false; x13 = 17
        dut.u_imem.memory[33] = encode_branch(3'b100, 3, 1, 12);
        dut.u_imem.memory[34] = encode_addi(13, 0, 17);
        dut.u_imem.memory[35] = encode_jal(0, 8);
        dut.u_imem.memory[36] = encode_addi(13, 0, 99);

        // BGE not taken: signed -1 >= 1 is false; x14 = 18
        dut.u_imem.memory[37] = encode_branch(3'b101, 4, 5, 12);
        dut.u_imem.memory[38] = encode_addi(14, 0, 18);
        dut.u_imem.memory[39] = encode_jal(0, 8);
        dut.u_imem.memory[40] = encode_addi(14, 0, 99);

        // BLTU taken: unsigned 1 < 0xFFFFFFFF; x15 = 19
        dut.u_imem.memory[41] = encode_branch(3'b110, 5, 4, 12);
        dut.u_imem.memory[42] = encode_addi(15, 0, 99);
        dut.u_imem.memory[43] = encode_jal(0, 8);
        dut.u_imem.memory[44] = encode_addi(15, 0, 19);

        // BGEU not taken: unsigned 1 >= 0xFFFFFFFF is false; x16 = 20
        dut.u_imem.memory[45] = encode_branch(3'b111, 5, 4, 12);
        dut.u_imem.memory[46] = encode_addi(16, 0, 20);
        dut.u_imem.memory[47] = encode_jal(0, 8);
        dut.u_imem.memory[48] = encode_addi(16, 0, 99);

repeat (2) @(posedge clk);
#1 reset = 0;

repeat (65) begin
    @(posedge clk);
    #1;
    $display("TRACE: PC=%h INSTR=%h x1=%h x2=%h x6=%h",
             pc, instruction,
             dut.u_regfile.regs[1],
             dut.u_regfile.regs[2],
             dut.u_regfile.regs[6]);
end

        check_reg(6,  10, "BEQ taken");
        check_reg(7,  11, "BNE taken");
        check_reg(8,  12, "BLT signed taken");
        check_reg(9,  13, "BGE signed taken");
        check_reg(10, 14, "BLTU not taken");
        check_reg(11, 15, "BGEU taken");
        check_reg(12, 16, "BNE not taken");
        check_reg(13, 17, "BLT not taken");
        check_reg(14, 18, "BGE not taken");
        check_reg(15, 19, "BLTU taken");
        check_reg(16, 20, "BGEU not taken");

        $display("======================================");
        $display("ALL BRANCH TESTS PASSED");
        $display("======================================");

        $finish;
    end

endmodule
