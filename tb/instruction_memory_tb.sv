`timescale 1ns/1ps

module instruction_memory_tb;

    logic [31:0] address;
    logic [31:0] instruction;

    integer passed = 0;
    integer failed = 0;

    instruction_memory dut (
        .address(address),
        .instruction(instruction)
    );

    initial begin
        $display("Starting Instruction Memory Tests");

        // Load instructions into memory
        dut.memory[0] = 32'h002081B3; // ADD x3, x1, x2
        dut.memory[1] = 32'h402081B3; // SUB x3, x1, x2
        dut.memory[2] = 32'h00508193; // ADDI x3, x1, 5
        dut.memory[3] = 32'h0020F1B3; // AND x3, x1, x2

        // Test 1: ADD at address 0
        address = 32'h00000000;
        #10;

        if (instruction === 32'h002081B3) begin
            $display("PASS: ADD at address 0");
            passed = passed + 1;
        end else begin
            $display("FAIL: Expected 002081B3, got %08h",
                     instruction);
            failed = failed + 1;
        end

        // Test 2: SUB at address 4
        address = 32'h00000004;
        #10;

        if (instruction === 32'h402081B3) begin
            $display("PASS: SUB at address 4");
            passed = passed + 1;
        end else begin
            $display("FAIL: Expected 402081B3, got %08h",
                     instruction);
            failed = failed + 1;
        end

        // Test 3: ADDI at address 8
        address = 32'h00000008;
        #10;

        if (instruction === 32'h00508193) begin
            $display("PASS: ADDI at address 8");
            passed = passed + 1;
        end else begin
            $display("FAIL: Expected 00508193, got %08h",
                     instruction);
            failed = failed + 1;
        end

        // Test 4: AND at address 12
        address = 32'h0000000C;
        #10;

        if (instruction === 32'h0020F1B3) begin
            $display("PASS: AND at address 12");
            passed = passed + 1;
        end else begin
            $display("FAIL: Expected 0020F1B3, got %08h",
                     instruction);
            failed = failed + 1;
        end

        // Test 5: Uninitialized location returns NOP
        address = 32'h00000010;
        #10;

        if (instruction === 32'h00000013) begin
            $display("PASS: Uninitialized location returns NOP");
            passed = passed + 1;
        end else begin
            $display("FAIL: Expected NOP, got %08h", instruction);
            failed = failed + 1;
        end

        // Test 6: Unaligned address returns NOP
        address = 32'h00000001;
        #10;

        if (instruction === 32'h00000013) begin
            $display("PASS: Unaligned address returns NOP");
            passed = passed + 1;
        end else begin
            $display("FAIL: Unaligned address did not return NOP");
            failed = failed + 1;
        end

        // Test 7: Out-of-range address returns NOP
        address = 32'h00000400;
        #10;

        if (instruction === 32'h00000013) begin
            $display("PASS: Out-of-range address returns NOP");
            passed = passed + 1;
        end else begin
            $display("FAIL: Out-of-range address did not return NOP");
            failed = failed + 1;
        end

        // Summary
        $display("-----------------------------------");
        $display("INSTRUCTION MEMORY SUMMARY: %0d passed, %0d failed",
                 passed, failed);

        if (failed == 0)
            $display("ALL INSTRUCTION MEMORY TESTS PASSED");
        else
            $display("INSTRUCTION MEMORY TESTS FAILED");

        $finish;
    end

endmodule
