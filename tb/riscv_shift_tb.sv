`timescale 1ns/1ps

module riscv_shift_tb;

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

    // 10 ns clock period
    initial clk = 0;
    always #5 clk = ~clk;

    // Check a register's final value
    task check_register(
        input integer reg_number,
        input logic [31:0] expected,
        input string test_name
    );
        begin
            if (dut.u_regfile.regs[reg_number] === expected) begin
                $display(
                    "PASS: %s | x%0d = %08h",
                    test_name,
                    reg_number,
                    dut.u_regfile.regs[reg_number]
                );
                passed = passed + 1;
            end else begin
                $display(
                    "FAIL: %s | x%0d expected=%08h actual=%08h",
                    test_name,
                    reg_number,
                    expected,
                    dut.u_regfile.regs[reg_number]
                );
                failed = failed + 1;
            end
        end
    endtask

    initial begin
        reset = 1;
        passed = 0;
        failed = 0;

        // Initialize instruction memory with NOPs
        for (i = 0; i < 256; i = i + 1)
            dut.u_imem.memory[i] = 32'h00000013;

        // ------------------------------------------------
        // Setup operands
        // ------------------------------------------------

        dut.u_imem.memory[0]  = 32'h00500093; // ADDI x1,x0,5
        dut.u_imem.memory[1]  = 32'h01000113; // ADDI x2,x0,16
        dut.u_imem.memory[2]  = 32'hFF000193; // ADDI x3,x0,-16

        // ------------------------------------------------
        // Shift tests
        // ------------------------------------------------

        dut.u_imem.memory[3]  = 32'h00209213; // SLLI x4,x1,2 = 20
        dut.u_imem.memory[4]  = 32'h00009293; // SLLI x5,x1,0 = 5
        dut.u_imem.memory[5]  = 32'h01F09313; // SLLI x6,x1,31
        dut.u_imem.memory[6]  = 32'h00215393; // SRLI x7,x2,2 = 4
        dut.u_imem.memory[7]  = 32'h00015413; // SRLI x8,x2,0 = 16
        dut.u_imem.memory[8]  = 32'h01F15493; // SRLI x9,x2,31 = 0
        dut.u_imem.memory[9]  = 32'h4021D513; // SRAI x10,x3,2 = -4
        dut.u_imem.memory[10] = 32'h0001D593; // SRAI x11,x3,0 = -16
        dut.u_imem.memory[11] = 32'h41F1D613; // SRAI x12,x3,31 = -1

        // SRLI versus SRAI on a negative value
        dut.u_imem.memory[12] = 32'h0021D693; // SRLI x13,x3,2 = 0x3FFFFFFC
        dut.u_imem.memory[13] = 32'h4021D713; // SRAI x14,x3,2 = -4

        // Release reset after initialization
        #12;
        reset = 0;

        // Allow the program to execute
        repeat (20) @(negedge clk);
        #1;

        $display("");
        $display("======================================");
        $display(" RISC-V SHIFT INSTRUCTION TESTS");
        $display("======================================");

        check_register(4,  32'd20,       "SLLI shift by 2");
        check_register(5,  32'd5,        "SLLI shift by 0");
        check_register(6,  32'h80000000, "SLLI shift by 31");
        check_register(7,  32'd4,        "SRLI shift by 2");
        check_register(8,  32'd16,       "SRLI shift by 0");
        check_register(9,  32'd0,        "SRLI shift by 31");
        check_register(10, 32'hFFFFFFFC, "SRAI negative value by 2");
        check_register(11, 32'hFFFFFFF0, "SRAI shift by 0");
        check_register(12, 32'hFFFFFFFF, "SRAI negative value by 31");
        check_register(13, 32'h3FFFFFFC, "SRLI negative operand");
        check_register(14, 32'hFFFFFFFC, "SRAI negative operand");

        $display("--------------------------------------");
        $display("Passed: %0d", passed);
        $display("Failed: %0d", failed);
        $display("======================================");

        if (failed == 0)
            $display("SHIFT TESTS PASSED");
        else
            $display("SHIFT TESTS FAILED");

        $finish;
    end

endmodule
