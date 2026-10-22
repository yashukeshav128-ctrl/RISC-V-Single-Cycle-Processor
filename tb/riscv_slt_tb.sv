`timescale 1ns/1ps

module riscv_slt_tb;

    logic clk;
    logic reset;

    logic [31:0] pc;
    logic [31:0] instruction;
    logic illegal_instruction;

    integer i;
    integer passed;
    integer failed;

    riscv_cpu dut (
        .clk(clk),
        .reset(reset),
        .pc_out(pc),
        .instruction_out(instruction),
        .illegal_instruction(illegal_instruction)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    task check_register(
        input integer reg_number,
        input logic [31:0] expected,
        input string test_name
    );
        begin
            if (dut.u_regfile.regs[reg_number] === expected) begin
                $display("PASS: %s | x%0d = %08h",
                         test_name, reg_number,
                         dut.u_regfile.regs[reg_number]);
                passed = passed + 1;
            end else begin
                $display("FAIL: %s | x%0d expected=%08h actual=%08h",
                         test_name, reg_number, expected,
                         dut.u_regfile.regs[reg_number]);
                failed = failed + 1;
            end
        end
    endtask

    initial begin
        reset = 1;
        passed = 0;
        failed = 0;

        for (i = 0; i < 256; i = i + 1)
            dut.u_imem.memory[i] = 32'h00000013;

        // Setup operands
        dut.u_imem.memory[0] = 32'hFFF00093; // ADDI x1,x0,-1
        dut.u_imem.memory[1] = 32'h00300113; // ADDI x2,x0,3
        dut.u_imem.memory[2] = 32'h00500193; // ADDI x3,x0,5

        // Signed comparisons: SLT
        dut.u_imem.memory[3] = 32'h0020A233; // SLT x4,x1,x2: -1 < 3 => 1
        dut.u_imem.memory[4] = 32'h0011A2B3; // SLT x5,x3,x1: 5 < -1 => 0
        dut.u_imem.memory[5] = 32'h0031A333; // SLT x6,x3,x3: 5 < 5 => 0

        // Unsigned comparisons: SLTU
        dut.u_imem.memory[6] = 32'h0020B3B3; // SLTU x7,x1,x2: 0xFFFFFFFF < 3 => 0
        dut.u_imem.memory[7] = 32'h0011B433; // SLTU x8,x3,x1: 5 < 0xFFFFFFFF => 1
        dut.u_imem.memory[8] = 32'h0031B4B3; // SLTU x9,x3,x3: 5 < 5 => 0

        #12;
        reset = 0;

        repeat (15) @(negedge clk);
        #1;

        $display("");
        $display("======================================");
        $display(" RISC-V SLT / SLTU TESTS");
        $display("======================================");

        check_register(4, 32'd1, "SLT: -1 < 3");
        check_register(5, 32'd0, "SLT: 5 < -1");
        check_register(6, 32'd0, "SLT: equal operands");
        check_register(7, 32'd0, "SLTU: 0xFFFFFFFF < 3");
        check_register(8, 32'd1, "SLTU: 5 < 0xFFFFFFFF");
        check_register(9, 32'd0, "SLTU: equal operands");

        $display("--------------------------------------");
        $display("Passed: %0d", passed);
        $display("Failed: %0d", failed);
        $display("======================================");

        if (failed == 0)
            $display("SLT/SLTU TESTS PASSED");
        else
            $display("SLT/SLTU TESTS FAILED");

        $finish;
    end

endmodule
