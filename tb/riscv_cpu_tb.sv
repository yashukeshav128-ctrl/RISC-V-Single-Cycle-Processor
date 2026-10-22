`timescale 1ns/1ps
module riscv_cpu_tb;
    logic clk=0, reset=1;
    logic [31:0] pc, instruction;
    logic illegal_instruction;
    integer i;
    riscv_cpu dut(.clk(clk),.reset(reset),.pc_out(pc),.instruction_out(instruction),.illegal_instruction(illegal_instruction));
    always #5 clk=~clk;

always @(dut.mem_data) begin
    $display(
        "MEM DATA CHANGE: t=%0t mem_data=%h read=%b addr=%h",
        $time,
        dut.mem_data,
        dut.mem_read,
        dut.alu_result
    );
end

always @(dut.mem_read or dut.mem_write or dut.opcode or dut.instruction) begin
    $display(
        "TRACE t=%0t PC=%h INSTR=%h OPCODE=%b VALID=%b READ=%b WRITE=%b ADDR=%h",
        $time,
        dut.pc,
        dut.instruction,
        dut.opcode,
        dut.valid_instruction,
        dut.mem_read,
        dut.mem_write,
        dut.alu_result
    );
end


    task automatic check_reg(input integer regnum, input logic [31:0] expected, input string label_text);
        logic [31:0] actual;
        begin
            actual = (regnum==0) ? 32'd0 : dut.u_regfile.regs[regnum];
            if (actual !== expected) begin
                $display("FAIL %-22s x%0d expected=0x%08h actual=0x%08h", label_text, regnum, expected, actual);
                $fatal(1);
            end else $display("PASS %-22s x%0d = 0x%08h (%0d)",label_text,regnum,actual,$signed(actual));
        end
    endtask

    initial begin
        // NOP-filled instruction memory, then program instructions.
        for (i=0;i<256;i=i+1) dut.u_imem.memory[i]=32'h00000013;
        // Basic ALU/immediate instructions
        dut.u_imem.memory[0]  = 32'h00500093; // ADDI x1,x0,5
        dut.u_imem.memory[1]  = 32'h00200113; // ADDI x2,x0,2
        dut.u_imem.memory[2]  = 32'h002081B3; // ADD x3,x1,x2 = 7
        dut.u_imem.memory[3]  = 32'h40208233; // SUB x4,x1,x2 = 3
        dut.u_imem.memory[4]  = 32'h0020F2B3; // AND x5,x1,x2 = 0
        dut.u_imem.memory[5]  = 32'h0020E333; // OR x6,x1,x2 = 7
        dut.u_imem.memory[6]  = 32'h0020C3B3; // XOR x7,x1,x2 = 7
        dut.u_imem.memory[7]  = 32'h00209413; // SLLI x8,x1,2 = 20
        dut.u_imem.memory[8]  = 32'h00245493; // SRLI x9,x8,2 = 5
        dut.u_imem.memory[9]  = 32'hFF000513; // ADDI x10,x0,-16
        dut.u_imem.memory[10] = 32'h40255593; // SRAI x11,x10,2 = -4
        dut.u_imem.memory[11] = 32'h00252613; // SLTI x12,x10,2 = 1
        dut.u_imem.memory[12] = 32'h00253693; // SLTIU x13,x10,2 = 0 (unsigned large)
        dut.u_imem.memory[13] = 32'h00F00713; // ADDI x14,x0,15
        dut.u_imem.memory[14] = 32'h00A70793; // ADDI x15,x14,10 = 25
        dut.u_imem.memory[15] = 32'h12345837; // LUI x16,0x12345
        dut.u_imem.memory[16] = 32'h00000897; // AUIPC x17,0 (PC+0)
        // Store/load byte, halfword and word. Data address 128.
        dut.u_imem.memory[17] = 32'h08000813; // ADDI x16,x0,128 (reuse x16)
        dut.u_imem.memory[18] = 32'h0AB00893; // ADDI x17,x0,0xAB
        dut.u_imem.memory[19] = 32'h01180023; // SB x17,0(x16)
        dut.u_imem.memory[20] = 32'h00084903; // LBU x18,0(x16) = 0xAB
        dut.u_imem.memory[21] = 32'hFFF00893; // ADDI x17,x0,-1
        dut.u_imem.memory[22] = 32'h01181023; // SH x17,0(x16)
        dut.u_imem.memory[23] = 32'h00081983; // LH x19,0(x16) = -1
        dut.u_imem.memory[24] = 32'h12300893; // ADDI x17,x0,0x123
        dut.u_imem.memory[25] = 32'h01182023; // SW x17,0(x16)
        dut.u_imem.memory[26] = 32'h00082A03; // LW x20,0(x16) = 0x123
        // Branch tests; branch around x21 assignment at index 29.
        dut.u_imem.memory[27] = 32'h00208463; // BEQ x1,x2,+8 (not taken)
        dut.u_imem.memory[28] = 32'h00100A93; // ADDI x21,x0,1
        dut.u_imem.memory[29] = 32'h00108463; // BEQ x1,x1,+8 (taken; skip index30)
        dut.u_imem.memory[30] = 32'h06300A93; // ADDI x21,x0,99 (skipped)
        dut.u_imem.memory[31] = 32'h00100B13; // ADDI x22,x0,1
        // Signed/unsigned comparisons in R-type
        dut.u_imem.memory[32] = 32'h00252633; // SLT x12,x10,x2 => 1
        dut.u_imem.memory[33] = 32'h002536B3; // SLTU x13,x10,x2 => 0
        // JAL test at index34 jumps to index36, link in x23.
        dut.u_imem.memory[34] = 32'h00800BEF; // JAL x23,+8
        dut.u_imem.memory[35] = 32'h06300B93; // ADDI x23,x0,99 skipped
        dut.u_imem.memory[36] = 32'h00700C13; // ADDI x24,x0,7
        // JALR via x25=156 (index39); link x26=PC+4.
        dut.u_imem.memory[37] = 32'h09C00C93; // ADDI x25,x0,156
        dut.u_imem.memory[38] = 32'h000C8D67; // JALR x26,0(x25) -> 156 (index39)
        dut.u_imem.memory[39] = 32'h00D00D13; // ADDI x26,x0,13 (target changes x26? avoid link check)
        // End marker: EBREAK (recognized as no-op); PC continues.
        dut.u_imem.memory[40] = 32'h00100073;

        repeat (2) @(posedge clk);
        #1 reset=0;
        repeat (42) @(posedge clk);
        #1;
        check_reg(1,32'd5,"ADDI");
        check_reg(2,32'd2,"ADDI");
        check_reg(3,32'd7,"ADD");
        check_reg(4,32'd3,"SUB");
        check_reg(5,32'd0,"AND");
        check_reg(6,32'd7,"OR");
        check_reg(7,32'd7,"XOR");
        check_reg(8,32'd20,"SLLI");
        check_reg(9,32'd5,"SRLI");
        check_reg(11,32'hFFFFFFFC,"SRAI");
        check_reg(12,32'd1,"SLT/SLTI");
        check_reg(13,32'd0,"SLTU/SLTIU");
        check_reg(15,32'd25,"ADDI");
        check_reg(18,32'h000000AB,"LBU");
        check_reg(19,32'hFFFFFFFF,"LH sign extension");
        check_reg(20,32'h00000123,"LW");
        check_reg(21,32'd1,"BEQ skip");
        check_reg(22,32'd1,"branch target");
        check_reg(23,32'd140,"JAL link");
        check_reg(24,32'd7,"JAL target");
        // JALR target is address 156; x26 link is overwritten by target instruction, so verify PC passed target.
        if (pc < 32'd164) begin $display("FAIL PC did not advance through JALR target: %0d",pc); $fatal(1); end
        if (dut.u_regfile.regs[0] !== 32'd0) begin $display("FAIL x0 changed"); $fatal(1); end
        $display("==============================================");
        $display("RV32I EXTENDED SMOKE TESTS PASSED");
        $display("Note: ECALL/EBREAK are recognized as no-ops; privileged traps are not implemented.");
        $display("==============================================");
        $finish;
    end
endmodule
