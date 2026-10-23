module instruction_memory_tb;

    logic [31:0] pc;
    logic [31:0] instruction;

    instruction_memory dut (
        .pc(pc),
        .instruction(instruction)
    );

    initial begin
        $display("Starting Instruction Memory Tests");

        pc = 32'h00000000;
        #10;
        $display("PC = %08h, Instruction = %08h",
                 pc, instruction);
        if (instruction !== 32'h002081B3)
            $fatal(1, "ADD instruction test FAILED");

        pc = 32'h00000004;
        #10;
        $display("PC = %08h, Instruction = %08h",
                 pc, instruction);
        if (instruction !== 32'h402081B3)
            $fatal(1, "SUB instruction test FAILED");

        pc = 32'h00000008;
        #10;
        $display("PC = %08h, Instruction = %08h",
                 pc, instruction);
        if (instruction !== 32'h00508193)
            $fatal(1, "ADDI instruction test FAILED");

        pc = 32'h0000000C;
        #10;
        $display("PC = %08h, Instruction = %08h",
                 pc, instruction);
        if (instruction !== 32'h0020F1B3)
            $fatal(1, "AND instruction test FAILED");

        $display("INSTRUCTION MEMORY TESTS PASSED");
        $finish;
    end

endmodule
