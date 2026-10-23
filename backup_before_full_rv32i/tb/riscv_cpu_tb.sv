module riscv_cpu_tb;
    logic clk;
    logic reset;

    riscv_cpu dut (.clk(clk), .reset(reset));

    initial clk = 1'b0;
    always #5 clk = ~clk;

    initial begin
        $display("======================================");
        $display("   RISC-V JALR + SHIFT INSTRUCTION TEST");
        $display("======================================");

        reset = 1'b1;
        repeat (2) @(negedge clk);
        reset = 1'b0;

        // Executed PCs: 0,4,8,12,16,20,24,28,32,36,40,56.
        repeat (12) begin
            @(posedge clk);
            #1;
            $display("PC=%0d | x3=%0d | x4=%0d | x7=%0d | x12=%0d",
                     dut.pc,
                     dut.register_file_unit.registers[3],
                     dut.register_file_unit.registers[4],
                     $signed(dut.register_file_unit.registers[7]),
                     dut.register_file_unit.registers[12]);
        end

        if (dut.register_file_unit.registers[1] !== 32'd5)
            $fatal(1, "FAIL: ADDI setup x1");
        if (dut.register_file_unit.registers[2] !== 32'd2)
            $fatal(1, "FAIL: ADDI setup x2");
        if (dut.register_file_unit.registers[3] !== 32'd20)
            $fatal(1, "FAIL: SLLI result should be 20");
        if (dut.register_file_unit.registers[4] !== 32'd5)
            $fatal(1, "FAIL: SRLI result should be 5");
        if (dut.register_file_unit.registers[6] !== 32'hFFFFFFF0)
            $fatal(1, "FAIL: negative-value setup x6");
        if (dut.register_file_unit.registers[7] !== 32'hFFFFFFFC)
            $fatal(1, "FAIL: SRAI result should be -4");
        if (dut.register_file_unit.registers[8] !== 32'd20)
            $fatal(1, "FAIL: SLL result should be 20");
        if (dut.register_file_unit.registers[9] !== 32'h3FFFFFFC)
            $fatal(1, "FAIL: SRL result should be 0x3FFFFFFC");
        if (dut.register_file_unit.registers[10] !== 32'hFFFFFFFC)
            $fatal(1, "FAIL: SRA result should be -4");
        if (dut.register_file_unit.registers[11] !== 32'd56)
            $fatal(1, "FAIL: JALR base address setup x11");
        if (dut.register_file_unit.registers[12] !== 32'd44)
            $fatal(1, "FAIL: JALR return address should be 44");
        if (dut.register_file_unit.registers[13] !== 32'd0)
            $fatal(1, "FAIL: JALR did not skip the two instructions");
        if (dut.register_file_unit.registers[14] !== 32'd77)
            $fatal(1, "FAIL: JALR target instruction did not execute");
        if (dut.pc !== 32'd60)
            $fatal(1, "FAIL: final PC should be 60");

        $display("--------------------------------------");
        $display("SLLI  PASS: x3  = 20");
        $display("SRLI  PASS: x4  = 5");
        $display("SRAI  PASS: x7  = -4");
        $display("SLL   PASS: x8  = 20");
        $display("SRL   PASS: x9  = 0x3FFFFFFC");
        $display("SRA   PASS: x10 = -4");
        $display("JALR  PASS: target PC = 56, link x12 = 44");
        $display("SKIP  PASS: x13 remains zero; x14 = 77");
        $display("ALL JALR + SHIFT TESTS PASSED!");
        $display("--------------------------------------");
        $finish;
    end

    initial begin
        #300;
        $fatal(1, "TIMEOUT");
    end
endmodule
