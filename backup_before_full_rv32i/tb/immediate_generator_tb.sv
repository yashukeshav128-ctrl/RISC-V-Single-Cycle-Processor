module immediate_generator_tb;

    logic [31:0] instruction;
    logic [31:0] immediate;

    immediate_generator dut (
        .instruction(instruction),
        .immediate(immediate)
    );

    initial begin

        $display("Starting Immediate Generator Tests");

        // ADDI x3, x1, 5
        instruction = 32'h00508193;
        #10;
        $display("ADDI immediate = %0d", $signed(immediate));
        if (immediate !== 32'd5)
            $fatal(1, "ADDI test FAILED");

        // ADDI x3, x1, -1
        instruction = 32'hFFF08193;
        #10;
        $display("Negative immediate = %0d",
                 $signed(immediate));
        if (immediate !== 32'hFFFFFFFF)
            $fatal(1, "Negative immediate test FAILED");

        // SW x2, 8(x1)
        instruction = 32'h0020A423;
        #10;
        $display("SW immediate = %0d", $signed(immediate));
        if (immediate !== 32'd8)
            $fatal(1, "SW test FAILED");

        // BEQ x1, x2, +8
        instruction = 32'h00208463;
        #10;
        $display("BEQ immediate = %0d", $signed(immediate));
        if (immediate !== 32'd8)
            $fatal(1, "BEQ test FAILED");

        $display("IMMEDIATE GENERATOR TESTS PASSED");

        $finish;
    end

endmodule
