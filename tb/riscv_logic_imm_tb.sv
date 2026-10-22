`timescale 1ns/1ps

module riscv_logic_imm_tb;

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

        // Initialize instruction memory with NOPs.
        for (i = 0; i < 256; i = i + 1)
            dut.u_imem.memory[i] = 32'h00000013;

        // Setup operands.
        dut.u_imem.memory[0] = 32'h0F000093; // ADDI x1,x0,240
        dut.u_imem.memory[1] = 32'h0CC00113; // ADDI x2,x0,204

        // ANDI tests.
        dut.u_imem.memory[2] = 32'h0CC0F193; // ANDI x3,x1,204 => 192
        dut.u_imem.memory[3] = 32'h0000F213; // ANDI x4,x1,0 => 0

        // ORI tests.
        dut.u_imem.memory[4] = 32'h0CC0E293; // ORI x5,x1,204 => 252
        dut.u_imem.memory[5] = 32'h0000E313; // ORI x6,x1,0 => 240

        // XORI tests.
        dut.u_imem.memory[6] = 32'h0CC0C393; // XORI x7,x1,204 => 60
        dut.u_imem.memory[7] = 32'h0000C413; // XORI x8,x1,0 => 240

        // Check negative immediate sign extension.
        dut.u_imem.memory[8] = 32'hFFF0F493; // ANDI x9,x1,-1 => 240
        dut.u_imem.memory[9] = 32'hFFF0E513; // ORI x10,x1,-1 => 0xFFFFFFFF
        dut.u_imem.memory[10] = 32'hFFF0C593; // XORI x11,x1,-1 => 0xFFFFFF0F

        #12;
        reset = 0;

        repeat (18) @(negedge clk);
        #1;

        $display("");
        $display("======================================");
        $display(" RISC-V ANDI / ORI / XORI TESTS");
        $display("======================================");

        check_register(3,  32'd192,       "ANDI: 240 & 204");
        check_register(4,  32'd0,         "ANDI: immediate zero");
        check_register(5,  32'd252,       "ORI: 240 | 204");
        check_register(6,  32'd240,       "ORI: immediate zero");
        check_register(7,  32'd60,        "XORI: 240 ^ 204");
        check_register(8,  32'd240,       "XORI: immediate zero");
        check_register(9,  32'd240,       "ANDI: immediate -1");
        check_register(10, 32'hFFFFFFFF,  "ORI: immediate -1");
        check_register(11, 32'hFFFFFF0F,  "XORI: immediate -1");

        $display("--------------------------------------");
        $display("Passed: %0d", passed);
        $display("Failed: %0d", failed);
        $display("======================================");

        if (failed == 0)
            $display("LOGIC IMMEDIATE TESTS PASSED");
        else
            $display("LOGIC IMMEDIATE TESTS FAILED");

        $finish;
    end

endmodule
