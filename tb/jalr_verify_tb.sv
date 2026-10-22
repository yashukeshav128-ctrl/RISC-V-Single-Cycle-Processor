`timescale 1ns/1ps

module jalr_verify_tb;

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

        // Address 0: x1 = 13
        dut.u_imem.memory[0] = 32'h00D00093;

        // Address 4: JALR x2, 0(x1)
        // Target = 13 & 0xFFFFFFFE = 12
        // Return address = 8
        dut.u_imem.memory[1] = 32'h00008167;

        // Address 8: Must be skipped by JALR.
        dut.u_imem.memory[2] = 32'h06300193;

        // Address 12: Target instruction; x3 = 7
        dut.u_imem.memory[3] = 32'h00700193;

        repeat (2) @(posedge clk);
        #1 reset = 0;

        // Execute x1 = 13.
        repeat (1) @(posedge clk);
        #1;

        check_value(
            dut.u_regfile.regs[1] === 32'd13,
            "Setup: x1 contains target address 13"
        );

        // Execute JALR.
        @(posedge clk);
        #1;

        check_value(
            pc_out === 32'd12,
            "JALR clears bit 0 and jumps to address 12"
        );

        check_value(
            dut.u_regfile.regs[2] === 32'd8,
            "JALR writes return address PC+4 to x2"
        );

        // Execute the target instruction.
        @(posedge clk);
        #1;

        check_value(
            dut.u_regfile.regs[3] === 32'd7,
            "Target instruction executes"
        );

        check_value(
            illegal_instruction === 1'b0,
            "Valid target instruction is not marked illegal"
        );

        $display("----------------------------------------");
        $display("JALR TEST SUMMARY: %0d passed, %0d failed",
                 passed, failed);

        if (failed == 0)
            $display("JALR VERIFICATION PASSED");
        else
            $display("JALR VERIFICATION FAILED");

        $finish;
    end

endmodule
