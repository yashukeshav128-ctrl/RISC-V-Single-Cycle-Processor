`timescale 1ns/1ps

module riscv_u_imm_tb;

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

        // LUI: Load upper immediate.
        dut.u_imem.memory[0] = 32'h123452B7; // LUI x5,0x12345
        dut.u_imem.memory[1] = 32'h00001337; // LUI x6,0x00001
        dut.u_imem.memory[2] = 32'hFFFFF3B7; // LUI x7,0xFFFFF

        // AUIPC: Add upper immediate to current PC.
        dut.u_imem.memory[3] = 32'h12345417; // AUIPC x8,0x12345
        dut.u_imem.memory[4] = 32'h00000497; // AUIPC x9,0
        dut.u_imem.memory[5] = 32'hFFFFF537; // LUI x10,0xFFFFF

        #12;
        reset = 0;

        repeat (12) @(negedge clk);
        #1;

        $display("");
        $display("======================================");
        $display(" RISC-V LUI / AUIPC TESTS");
        $display("======================================");

        check_register(5,  32'h12345000, "LUI: upper immediate");
        check_register(6,  32'h00001000, "LUI: small immediate");
        check_register(7,  32'hFFFFF000, "LUI: all upper bits set");

        // Instructions are located at byte addresses 0, 4, 8, 12, 16...
        check_register(8,  32'h1234500C, "AUIPC: PC + upper immediate");
        check_register(9,  32'h00000010, "AUIPC: zero immediate");

        check_register(10, 32'hFFFFF000, "LUI: negative-looking upper pattern");

        $display("--------------------------------------");
        $display("Passed: %0d", passed);
        $display("Failed: %0d", failed);
        $display("======================================");

        if (failed == 0)
            $display("LUI/AUIPC TESTS PASSED");
        else
            $display("LUI/AUIPC TESTS FAILED");

        $finish;
    end

endmodule
