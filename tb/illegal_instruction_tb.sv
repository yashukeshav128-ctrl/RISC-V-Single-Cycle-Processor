`timescale 1ns/1ps

module illegal_instruction_tb;

    logic clk = 0;
    logic reset = 1;

    logic [31:0] pc_out;
    logic [31:0] instruction_out;
    logic illegal_instruction;

    integer i;
    integer passed = 0;
    integer failed = 0;

    riscv_cpu dut (
        .clk(clk),
        .reset(reset),
        .pc_out(pc_out),
        .instruction_out(instruction_out),
        .illegal_instruction(illegal_instruction)
    );

    always #5 clk = ~clk;

    task automatic check_value(
        input logic condition,
        input string test_name
    );
    begin
        if (condition === 1'b1) begin
            $display("PASS: %s", test_name);
            passed = passed + 1;
        end else begin
            $display("FAIL: %s", test_name);
            failed = failed + 1;
        end
    end
    endtask

    initial begin
        // Initialize instruction memory with NOPs.
        for (i = 0; i < 256; i = i + 1)
            dut.u_imem.memory[i] = 32'h00000013;

        // Address 0: x1 = 5
        dut.u_imem.memory[0] = 32'h00500093;

        // Address 4: unsupported opcode (0x7F).
        // This instruction must not modify x1.
        dut.u_imem.memory[1] = 32'h0000007F;

        // Address 8: valid instruction, x2 = 7
        dut.u_imem.memory[2] = 32'h00700113;

        repeat (2) @(posedge clk);
        #1 reset = 0;

        // Execute ADDI x1,x0,5.
// Check the first instruction before its execution.
@(negedge clk);
#1;

check_value(
    pc_out === 32'd0,
    "PC points to valid ADDI"
);

check_value(
    illegal_instruction === 1'b0,
    "Valid ADDI is not flagged as illegal"
);

// Execute ADDI x1,x0,5.
@(posedge clk);
#1;

check_value(
    dut.u_regfile.regs[1] === 32'd5,
    "Setup: x1 equals 5"
);
        // The next instruction has an unsupported opcode.
        @(negedge clk);
        #1;

        check_value(
            pc_out === 32'd4,
            "PC points to unsupported instruction"
        );

        check_value(
            illegal_instruction === 1'b1,
            "Unsupported opcode is flagged as illegal"
        );

        // Execute the unsupported instruction.
        @(posedge clk);
        #1;

        check_value(
            dut.u_regfile.regs[1] === 32'd5,
            "Invalid instruction does not modify x1"
        );

        check_value(
            pc_out === 32'd8,
            "PC advances past unsupported instruction"
        );

        // Execute the next valid instruction.
        @(posedge clk);
        #1;

        check_value(
            dut.u_regfile.regs[2] === 32'd7,
            "CPU executes valid instruction after invalid one"
        );

        check_value(
            illegal_instruction === 1'b0,
            "Following valid instruction is not flagged illegal"
        );

        $display("----------------------------------------");
        $display("ILLEGAL INSTRUCTION SUMMARY: %0d passed, %0d failed",
                 passed, failed);

        if (failed == 0)
            $display("ILLEGAL INSTRUCTION TEST PASSED");
        else
            $display("ILLEGAL INSTRUCTION TEST FAILED");

        $finish;
    end

endmodule

