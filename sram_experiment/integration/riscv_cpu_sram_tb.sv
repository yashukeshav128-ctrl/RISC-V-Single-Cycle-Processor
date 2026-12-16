`timescale 1ns/1ps

module riscv_cpu_sram_tb;

    logic clk;
    logic reset;

    logic [31:0] pc_out;
    logic [31:0] instruction_out;
    logic illegal_instruction;

    integer i;
    integer pass_count;
    integer fail_count;

    // ------------------------------------------------
    // DUT
    // ------------------------------------------------

    riscv_cpu_sram dut (
        .clk(clk),
        .reset(reset),
        .pc_out(pc_out),
        .instruction_out(instruction_out),
        .illegal_instruction(illegal_instruction)
    );

    // ------------------------------------------------
    // Clock generation
    // ------------------------------------------------

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // ------------------------------------------------
    // RISC-V instruction encoding functions
    // ------------------------------------------------

    function automatic [31:0] enc_i(
        input integer imm,
        input integer rs1,
        input integer funct3,
        input integer rd,
        input integer opcode
    );
        enc_i = {
            imm[11:0],
            rs1[4:0],
            funct3[2:0],
            rd[4:0],
            opcode[6:0]
        };
    endfunction

    function automatic [31:0] enc_s(
        input integer imm,
        input integer rs2,
        input integer rs1,
        input integer funct3
    );
        enc_s = {
            imm[11:5],
            rs2[4:0],
            rs1[4:0],
            funct3[2:0],
            imm[4:0],
            7'b0100011
        };
    endfunction

    function automatic [31:0] enc_b(
        input integer offset,
        input integer rs2,
        input integer rs1,
        input integer funct3
    );
        enc_b = {
            offset[12],
            offset[10:5],
            rs2[4:0],
            rs1[4:0],
            funct3[2:0],
            offset[4:1],
            offset[11],
            7'b1100011
        };
    endfunction

    function automatic [31:0] enc_j(
        input integer offset,
        input integer rd
    );
        enc_j = {
            offset[20],
            offset[10:1],
            offset[11],
            offset[19:12],
            rd[4:0],
            7'b1101111
        };
    endfunction

    // ------------------------------------------------
    // Register checking task
    // ------------------------------------------------

    task automatic check_reg(
        input integer reg_num,
        input logic [31:0] expected,
        input string test_name
    );
        begin
            if (dut.u_regfile.regs[reg_num] === expected) begin
                $display(
                    "PASS: %s | x%0d = %h",
                    test_name,
                    reg_num,
                    dut.u_regfile.regs[reg_num]
                );
                pass_count = pass_count + 1;
            end
            else begin
                $display(
                    "FAIL: %s | x%0d | Expected=%h Actual=%h",
                    test_name,
                    reg_num,
                    expected,
                    dut.u_regfile.regs[reg_num]
                );
                fail_count = fail_count + 1;
            end
        end
    endtask

    // ------------------------------------------------
    // Main test
    // ------------------------------------------------

    initial begin

        pass_count = 0;
        fail_count = 0;
        reset = 1;

        // Initialize instruction memory with NOPs.
        for (i = 0; i < 256; i = i + 1) begin
            dut.u_imem.memory[i] = 32'h00000013;
        end

        // ------------------------------------------------
        // PROGRAM
        // ------------------------------------------------

        // ADDI x1, x0, 90
        dut.u_imem.memory[0] = enc_i(90, 0, 0, 1, 7'b0010011);

        // ADDI x2, x0, 256
        dut.u_imem.memory[1] = enc_i(256, 0, 0, 2, 7'b0010011);

        // SB x1, 0(x2)
        dut.u_imem.memory[2] = enc_s(0, 1, 2, 0);

        // LBU x3, 0(x2)
        dut.u_imem.memory[3] = enc_i(0, 2, 4, 3, 7'b0000011);

        // ADDI x4, x0, 291
        dut.u_imem.memory[4] = enc_i(291, 0, 0, 4, 7'b0010011);

        // SH x4, 2(x2)
        dut.u_imem.memory[5] = enc_s(2, 4, 2, 1);

        // LHU x5, 2(x2)
        dut.u_imem.memory[6] = enc_i(2, 2, 5, 5, 7'b0000011);

        // SW x4, 4(x2)
        dut.u_imem.memory[7] = enc_s(4, 4, 2, 2);

        // LW x6, 4(x2)
        dut.u_imem.memory[8] = enc_i(4, 2, 2, 6, 7'b0000011);

        // ADDI x7, x0, 1
        dut.u_imem.memory[9] = enc_i(1, 0, 0, 7, 7'b0010011);

        // BEQ x7, x7, +8
        dut.u_imem.memory[10] = enc_b(8, 7, 7, 0);

        // ADDI x8, x0, 99 (should be skipped)
        dut.u_imem.memory[11] = enc_i(99, 0, 0, 8, 7'b0010011);

        // ADDI x8, x0, 42
        dut.u_imem.memory[12] = enc_i(42, 0, 0, 8, 7'b0010011);

        // JAL x9, +8
        dut.u_imem.memory[13] = enc_j(8, 9);

        // ADDI x10, x0, 77 (should be skipped)
        dut.u_imem.memory[14] = enc_i(77, 0, 0, 10, 7'b0010011);

        // ADDI x11, x0, 11
        dut.u_imem.memory[15] = enc_i(11, 0, 0, 11, 7'b0010011);

        // ADDI x12, x0, -128
        dut.u_imem.memory[16] = enc_i(-128, 0, 0, 12, 7'b0010011);

        // SB x12, 8(x2)
        dut.u_imem.memory[17] = enc_s(8, 12, 2, 0);

        // LB x13, 8(x2)
        dut.u_imem.memory[18] = enc_i(8, 2, 0, 13, 7'b0000011);

        // LBU x14, 8(x2)
        dut.u_imem.memory[19] = enc_i(8, 2, 4, 14, 7'b0000011);

        // ------------------------------------------------
        // RESET
        // ------------------------------------------------

        repeat (3) @(posedge clk);
        @(negedge clk);
        reset = 0;

        $display("\n========================================");
        $display(" SRAM-INTEGRATED RISC-V CPU TEST");
        $display("========================================");

        // ------------------------------------------------
        // Wait for SRAM initialization and CPU execution.
        // The initialization sweep clears all 1024 bytes.
        // ------------------------------------------------

        repeat (9000) @(posedge clk);

        // Allow the final instructions to settle.
        repeat (10) @(posedge clk);

        // ------------------------------------------------
        // REGISTER VERIFICATION
        // ------------------------------------------------

        $display("\n------------ REGISTER TESTS ------------");

        check_reg(1,  32'd90,       "ADDI");
        check_reg(2,  32'd256,      "ADDI address");
        check_reg(3,  32'd90,       "LBU after SB");
        check_reg(4,  32'd291,      "ADDI");
        check_reg(5,  32'd291,      "LHU after SH");
        check_reg(6,  32'd291,      "LW after SW");
        check_reg(7,  32'd1,        "ADDI");
        check_reg(8,  32'd42,       "BEQ branch");
        check_reg(9,  32'd56,       "JAL return address");
        check_reg(10, 32'd0,        "JAL skipped instruction");
        check_reg(11, 32'd11,       "Instruction after JAL");
        check_reg(12, 32'hFFFFFF80, "ADDI negative immediate");
        check_reg(13, 32'hFFFFFF80, "LB signed extension");
        check_reg(14, 32'd128,      "LBU zero extension");

        // ------------------------------------------------
        // PC VERIFICATION
        // ------------------------------------------------

        $display("\n------------ PC TEST ------------");

        if (pc_out >= 32'd80) begin
            $display("PASS: CPU program counter progressed: %h", pc_out);
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: PC did not progress correctly: %h", pc_out);
            fail_count = fail_count + 1;
        end

        // ------------------------------------------------
        // FINAL REPORT
        // ------------------------------------------------

        $display("\n========================================");
        $display(" SRAM CPU TEST SUMMARY");
        $display("========================================");

        $display("PASSED : %0d", pass_count);
        $display("FAILED : %0d", fail_count);

        if (fail_count == 0) begin
            $display("\nALL SRAM CPU TESTS PASSED!");
        end
        else begin
            $display("\nSRAM CPU TESTS FAILED!");
        end

        $display("========================================");

        $finish;
    end

    // ------------------------------------------------
    // Simulation timeout
    // ------------------------------------------------

    initial begin
        #200000;
        $display("ERROR: Simulation timeout!");
        $finish;
    end

endmodule
