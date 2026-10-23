`timescale 1ns/1ps

module instruction_decoder_tb;

logic [31:0] instruction;

logic [4:0] rs1;
logic [4:0] rs2;
logic [4:0] rd;

logic [2:0] alu_ctrl;
logic reg_write;
logic alu_src;
logic illegal_instr;

instruction_decoder dut (
    .instruction(instruction),
    .rs1(rs1),
    .rs2(rs2),
    .rd(rd),
    .alu_ctrl(alu_ctrl),
    .reg_write(reg_write),
    .alu_src(alu_src),
    .illegal_instr(illegal_instr)
);

initial begin

    // ADD x3, x1, x2
    instruction = 32'h002081B3;
    #10;

    $display("ADD: rs1=%0d rs2=%0d rd=%0d alu_ctrl=%b reg_write=%b illegal=%b",
             rs1, rs2, rd, alu_ctrl, reg_write, illegal_instr);

    if (rs1 !== 5'd1 ||
        rs2 !== 5'd2 ||
        rd !== 5'd3 ||
        alu_ctrl !== 3'b000 ||
        reg_write !== 1'b1 ||
        alu_src !== 1'b0 ||
        illegal_instr !== 1'b0)
        $fatal(1, "ADD decode failed");

    // SUB x3, x1, x2
    instruction = 32'h402081B3;
    #10;

    if (alu_ctrl !== 3'b001 ||
        reg_write !== 1'b1 ||
        illegal_instr !== 1'b0)
        $fatal(1, "SUB decode failed");

    // ADDI x3, x1, 5
    instruction = 32'h00508193;
    #10;

    $display("ADDI: rs1=%0d rd=%0d alu_ctrl=%b alu_src=%b",
             rs1, rd, alu_ctrl, alu_src);

    if (rs1 !== 5'd1 ||
        rd !== 5'd3 ||
        alu_ctrl !== 3'b000 ||
        reg_write !== 1'b1 ||
        alu_src !== 1'b1 ||
        illegal_instr !== 1'b0)
        $fatal(1, "ADDI decode failed");

    // Unsupported instruction
    instruction = 32'hFFFFFFFF;
    #10;

    if (illegal_instr !== 1'b1 ||
        reg_write !== 1'b0)
        $fatal(1, "Illegal instruction test failed");

    $display("INSTRUCTION DECODER TESTS PASSED");
    $finish;

end

endmodule
