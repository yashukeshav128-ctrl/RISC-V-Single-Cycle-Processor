`timescale 1ns/1ps

module program_counter_tb;

    logic clk;
    logic reset;
    logic [31:0] next_pc;
    logic [31:0] pc;

    integer passed = 0;
    integer failed = 0;

    program_counter dut (
        .clk(clk),
        .reset(reset),
        .next_pc(next_pc),
        .pc(pc)
    );

    // Generate a clock with a 10 ns period
    initial clk = 1'b0;
    always #5 clk = ~clk;

    initial begin
        $display("Starting Program Counter Tests");

        // Test 1: Reset
        reset = 1'b1;
        next_pc = 32'h00000000;

        @(posedge clk);
        #1;

        if (pc === 32'h00000000) begin
            $display("PASS: Reset PC = 0x%08h", pc);
            passed = passed + 1;
        end else begin
            $display("FAIL: Reset PC = 0x%08h", pc);
            failed = failed + 1;
        end

        // Test 2: Update PC to address 4
        @(negedge clk);
        reset = 1'b0;
        next_pc = 32'h00000004;

        @(posedge clk);
        #1;

        if (pc === 32'h00000004) begin
            $display("PASS: PC updated to 0x%08h", pc);
            passed = passed + 1;
        end else begin
            $display("FAIL: Expected 4, got 0x%08h", pc);
            failed = failed + 1;
        end

        // Test 3: Update PC to address 8
        @(negedge clk);
        next_pc = 32'h00000008;

        @(posedge clk);
        #1;

        if (pc === 32'h00000008) begin
            $display("PASS: PC updated to 0x%08h", pc);
            passed = passed + 1;
        end else begin
            $display("FAIL: Expected 8, got 0x%08h", pc);
            failed = failed + 1;
        end

        // Test 4: Update PC to a branch target
        @(negedge clk);
        next_pc = 32'h00000020;

        @(posedge clk);
        #1;

        if (pc === 32'h00000020) begin
            $display("PASS: PC updated to branch target 0x%08h", pc);
            passed = passed + 1;
        end else begin
            $display("FAIL: Branch target update failed");
            failed = failed + 1;
        end

        // Summary
        $display("-----------------------------------");
        $display("PC SUMMARY: %0d passed, %0d failed",
                 passed, failed);

        if (failed == 0)
            $display("ALL PROGRAM COUNTER TESTS PASSED");
        else
            $display("PROGRAM COUNTER TESTS FAILED");

        $finish;
    end

endmodule
