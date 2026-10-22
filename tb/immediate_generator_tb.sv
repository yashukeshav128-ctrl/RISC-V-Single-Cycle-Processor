`timescale 1ns/1ps

module immediate_generator_tb;

    logic [31:0] instruction;
    logic [31:0] immediate;

    // Instantiate Immediate Generator
    immediate_generator dut (
        .instruction(instruction),
        .immediate(immediate)
    );

    initial begin

        $display("======================================");
        $display(" Starting Immediate Generator Tests");
        $display("======================================");

        // Test 1: ADDI x3, x1, 5
        instruction = 32'h00508193;
        #10;
        $display("ADDI immediate = %0d", $signed(immediate));

        if (immediate !== 32'd5)
            $fatal(1, "ADDI positive immediate test FAILED");

        // Test 2: ADDI x3, x1, -1
        instruction = 32'hFFF08193;
        #10;
        $display("Negative immediate = %0d", $signed(immediate));

        if (immediate !== 32'hFFFFFFFF)
            $fatal(1, "ADDI negative immediate test FAILED");

        // Test 3: SW x2, 8(x1)
        instruction = 32'h0020A423;
        #10;
        $display("SW immediate = %0d", $signed(immediate));

        if (immediate !== 32'd8)
            $fatal(1, "SW immediate test FAILED");

        // Test 4: BEQ x1, x2, +8
        instruction = 32'h00208463;
        #10;
        $display("BEQ immediate = %0d", $signed(immediate));

        if (immediate !== 32'd8)
            $fatal(1, "BEQ immediate test FAILED");

        // Test 5: SLLI x3, x1, 3
        instruction = 32'h00309193;
        #10;
        $display("SLLI shift amount = %0d", immediate);

        if (immediate !== 32'd3)
            $fatal(1, "SLLI test FAILED");

        // Test 6: SRLI x3, x1, 4
        instruction = 32'h0040D193;
        #10;
        $display("SRLI shift amount = %0d", immediate);

        if (immediate !== 32'd4)
            $fatal(1, "SRLI test FAILED");

        // Test 7: SRAI x3, x1, 2
        instruction = 32'h4020D193;
        #10;
        $display("SRAI shift amount = %0d", immediate);

        if (immediate !== 32'd2)
            $fatal(1, "SRAI test FAILED");

        $display("======================================");
        $display(" IMMEDIATE GENERATOR TESTS PASSED");
        $display(" Total tests: 7");
        $display("======================================");

        $finish;

    end

endmodule
