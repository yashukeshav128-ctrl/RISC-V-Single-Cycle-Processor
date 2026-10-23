module program_counter_tb;

    logic clk;
    logic reset;
    logic pc_enable;
    logic [31:0] next_pc;
    logic [31:0] pc;

    program_counter dut (
        .clk(clk),
        .reset(reset),
        .pc_enable(pc_enable),
        .next_pc(next_pc),
        .pc(pc)
    );

    // Generate a clock with a 10 ns period
    initial clk = 1'b0;
    always #5 clk = ~clk;

    initial begin
        $display("Starting Program Counter Tests");

        // Reset the PC
        reset = 1'b1;
        pc_enable = 1'b0;
        next_pc = 32'h00000000;

        @(posedge clk);
        #1;
        if (pc !== 32'h00000000)
            $fatal(1, "Reset test FAILED");

        $display("RESET: PC = 0x%08h", pc);

        // Load address 4
        reset = 1'b0;
        pc_enable = 1'b1;
        next_pc = 32'h00000004;

        @(posedge clk);
        #1;
        if (pc !== 32'h00000004)
            $fatal(1, "PC update test FAILED");

        $display("UPDATE: PC = 0x%08h", pc);

        // Load address 8
        next_pc = 32'h00000008;

        @(posedge clk);
        #1;
        if (pc !== 32'h00000008)
            $fatal(1, "Second update test FAILED");

        $display("UPDATE: PC = 0x%08h", pc);

        // Disable PC update; it should hold at address 8
        pc_enable = 1'b0;
        next_pc = 32'h0000000C;

        @(posedge clk);
        #1;
        if (pc !== 32'h00000008)
            $fatal(1, "PC hold test FAILED");

        $display("HOLD: PC = 0x%08h", pc);
        $display("PROGRAM COUNTER TESTS PASSED");

        $finish;
    end

endmodule
