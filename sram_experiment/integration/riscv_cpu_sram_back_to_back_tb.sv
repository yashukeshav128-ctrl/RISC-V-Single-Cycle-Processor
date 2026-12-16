`timescale 1ns/1ps

module riscv_cpu_sram_back_to_back_tb;

    logic clk;
    logic reset;

    logic [31:0] pc_out;
    logic [31:0] instruction_out;
    logic illegal_instruction;

    integer i;
    integer timeout;
    integer passed;
    integer failed;
    integer transaction_count;
    integer stall_count;

    logic [31:0] previous_pc;
    logic [31:0] previous_instruction;

    riscv_cpu_sram dut (
        .clk                 (clk),
        .reset               (reset),
        .pc_out              (pc_out),
        .instruction_out     (instruction_out),
        .illegal_instruction (illegal_instruction)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Test checker
    task automatic check(
        input logic condition,
        input string message
    );
    begin
        if (condition) begin
            $display("PASS: %s", message);
            passed = passed + 1;
        end
        else begin
            $display("FAIL: %s", message);
            failed = failed + 1;
        end
    end
    endtask

    // Monitor memory transactions
    always @(posedge clk) begin
        if (!reset && dut.state == 3'd3 &&
            dut.memory_instruction) begin

            transaction_count = transaction_count + 1;

            $display(
                "MEM TRANSACTION %0d: PC=%08h INSTR=%08h",
                transaction_count,
                dut.pc,
                dut.instruction
            );
        end

        if (!reset && dut.state == 3'd4 &&
            !dut.controller_ready) begin

            stall_count = stall_count + 1;
        end
    end

    initial begin

        reset = 1;
        passed = 0;
        failed = 0;
        transaction_count = 0;
        stall_count = 0;

        $display("\n======================================");
        $display(" BACK-TO-BACK SRAM TRANSACTION TEST");
        $display("======================================\n");

        // -------------------------------------
        // Initialize instruction memory
        // -------------------------------------

        for (i = 0; i < 256; i = i + 1)
            dut.u_imem.memory[i] = 32'h00000013;

        // ADDI x1, x0, 256
        dut.u_imem.memory[0] = 32'h10000093;

        // ADDI x2, x0, 17
        dut.u_imem.memory[1] = 32'h01100113;

        // ADDI x3, x0, 34
        dut.u_imem.memory[2] = 32'h02200193;

        // SW x2, 0(x1)
        dut.u_imem.memory[3] = 32'h0020A023;

        // SW x3, 4(x1)
        dut.u_imem.memory[4] = 32'h0030A223;

        // LW x4, 0(x1)
        dut.u_imem.memory[5] = 32'h0000A203;

        // LW x5, 4(x1)
        dut.u_imem.memory[6] = 32'h0040A283;

        // SB x3, 8(x1)
        dut.u_imem.memory[7] = 32'h00308423;

        // LBU x6, 8(x1)
        dut.u_imem.memory[8] = 32'h0080C303;

        // SH x2, 10(x1)
        dut.u_imem.memory[9] = 32'h00209523;

        // LHU x7, 10(x1)
        dut.u_imem.memory[10] = 32'h00A0D383;

        // SW x3, 12(x1)
        dut.u_imem.memory[11] = 32'h0030A623;

        // LW x8, 12(x1)
        dut.u_imem.memory[12] = 32'h00C0A403;

        // JAL x0, 0
        dut.u_imem.memory[13] = 32'h0000006F;

        // -------------------------------------
        // Initial reset
        // -------------------------------------

        repeat (3) @(posedge clk);
        #1;
        reset = 0;

        $display("Waiting for SRAM initialization...");

        // -------------------------------------
        // Wait for all 10 memory operations
        // -------------------------------------

        timeout = 0;

        while (dut.u_regfile.regs[8] != 32'd34 &&
               timeout < 12000) begin

            @(negedge clk);
            timeout = timeout + 1;

        end

        #1;

        check(timeout < 12000,
              "CPU completed back-to-back memory program");

        // -------------------------------------
        // Register verification
        // -------------------------------------

        $display("\nREGISTER VERIFICATION:");

        check(dut.u_regfile.regs[1] == 32'd256,
              "Base address x1");

        check(dut.u_regfile.regs[2] == 32'd17,
              "Source register x2");

        check(dut.u_regfile.regs[3] == 32'd34,
              "Source register x3");

        check(dut.u_regfile.regs[4] == 32'd17,
              "First consecutive word load");

        check(dut.u_regfile.regs[5] == 32'd34,
              "Second consecutive word load");

        check(dut.u_regfile.regs[6] == 32'd34,
              "Byte store and unsigned byte load");

        check(dut.u_regfile.regs[7] == 32'd17,
              "Halfword store and unsigned halfword load");

        check(dut.u_regfile.regs[8] == 32'd34,
              "Final consecutive word load");

        // -------------------------------------
        // SRAM verification
        // -------------------------------------

        $display("\nSRAM BYTE VERIFICATION:");

        check(dut.u_sram.memory[256] == 8'h11,
              "SRAM byte 256");

        check(dut.u_sram.memory[257] == 8'h00,
              "SRAM byte 257");

        check(dut.u_sram.memory[258] == 8'h00,
              "SRAM byte 258");

        check(dut.u_sram.memory[259] == 8'h00,
              "SRAM byte 259");

        check(dut.u_sram.memory[260] == 8'h22,
              "SRAM byte 260");

        check(dut.u_sram.memory[261] == 8'h00,
              "SRAM byte 261");

        check(dut.u_sram.memory[262] == 8'h00,
              "SRAM byte 262");

        check(dut.u_sram.memory[263] == 8'h00,
              "SRAM byte 263");

        check(dut.u_sram.memory[264] == 8'h22,
              "SRAM byte 264");

        check(dut.u_sram.memory[265] == 8'h00,
              "SRAM byte 265");

        check(dut.u_sram.memory[266] == 8'h11,
              "SRAM byte 266");

        check(dut.u_sram.memory[267] == 8'h00,
              "SRAM byte 267");

        check(dut.u_sram.memory[268] == 8'h22,
              "SRAM byte 268");

        check(dut.u_sram.memory[269] == 8'h00,
              "SRAM byte 269");

        check(dut.u_sram.memory[270] == 8'h00,
              "SRAM byte 270");

        check(dut.u_sram.memory[271] == 8'h00,
              "SRAM byte 271");

        // -------------------------------------
        // Transaction and stall monitoring
        // -------------------------------------

        $display("\nTRANSACTION MONITOR:");

        $display("Transactions detected : %0d",
                 transaction_count);

        $display("PC stall cycles       : %0d",
                 stall_count);

        check(transaction_count == 10,
              "Exactly 10 memory transactions detected");

        check(stall_count > 0,
              "Memory wait-state stalls detected");

        timeout = 0;

        while (dut.u_sram_controller.state != 3'd0 &&
               timeout < 20) begin
            @(negedge clk);
            timeout = timeout + 1;
        end

        check(dut.u_sram_controller.state == 3'd0,
              "Controller returned to IDLE after response release");

        // -------------------------------------
        // Final report
        // -------------------------------------

        $display("\n======================================");
        $display("BACK-TO-BACK TEST SUMMARY");
        $display("======================================");

        $display("PASSED : %0d", passed);
        $display("FAILED : %0d", failed);

        if (failed == 0)
            $display("ALL BACK-TO-BACK TESTS PASSED!");
        else
            $display("BACK-TO-BACK TESTS FAILED!");

        $display("======================================\n");

        $finish;

    end

endmodule
