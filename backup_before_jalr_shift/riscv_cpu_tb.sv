module riscv_cpu_tb;

    logic clk;
    logic reset;

    riscv_cpu dut (
        .clk(clk),
        .reset(reset)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        $display("==============================");
        $display("       RISC-V JAL TEST");
        $display("==============================");

        reset = 1;
        repeat (2) @(negedge clk);
        reset = 0;

        repeat (3) begin
            @(posedge clk);
            #1;

            $display(
                "PC=%0d | x1=%0d | x2=%0d",
                dut.pc,
                dut.register_file_unit.registers[1],
                dut.register_file_unit.registers[2]
            );
        end

        // ADDI sets x1 to 5.
        // JAL at PC=4 saves PC+4=8 in x1 and jumps to PC=12.
        if (dut.register_file_unit.registers[1] !== 32'd8)
            $fatal(1, "FAIL: JAL return address is incorrect");

        // Instruction at address 8 must be skipped.
        // Instruction at address 12 sets x2 to 9.
        if (dut.register_file_unit.registers[2] !== 32'd9)
            $fatal(1, "FAIL: JAL target was not executed correctly");

        if (dut.pc !== 32'd16)
            $fatal(1, "FAIL: JAL final PC is incorrect");

        $display("------------------------------");
        $display("JAL TEST PASSED!");
        $display("Return address x1 = 8");
        $display("Target result x2 = 9");
        $display("Final PC = 16");
        $display("------------------------------");

        $finish;
    end

    initial begin
        #200;
        $fatal(1, "TIMEOUT");
    end

endmodule
