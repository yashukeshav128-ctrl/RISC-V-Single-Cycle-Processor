`timescale 1ns/1ps

module riscv_cpu_sram_write_reset_tb;

    logic clk;
    logic reset;

    logic [31:0] pc_out;
    logic [31:0] instruction_out;
    logic illegal_instruction;

    integer i;
    integer timeout;
    integer passed;
    integer failed;

    riscv_cpu_sram dut (
        .clk                 (clk),
        .reset               (reset),
        .pc_out              (pc_out),
        .instruction_out     (instruction_out),
        .illegal_instruction (illegal_instruction)
    );

    // Clock generation
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // Verification task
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

    initial begin

        reset  = 1'b1;
        passed = 0;
        failed = 0;

        $display("\n======================================");
        $display(" SRAM INTERRUPTED WRITE RESET TEST");
        $display("======================================\n");

        // -------------------------------------
        // Initialize instruction memory
        // -------------------------------------

        for (i = 0; i < 256; i = i + 1)
            dut.u_imem.memory[i] = 32'h00000013;

        // ADDI x1, x0, 256
        dut.u_imem.memory[0] = 32'h10008093;

        // LUI x2, 0x12345
        dut.u_imem.memory[1] = 32'h12345137;

        // ADDI x2, x2, 0x678
        dut.u_imem.memory[2] = 32'h67810113;

        // SW x2, 0(x1)
        dut.u_imem.memory[3] = 32'h0020A023;

        // LW x3, 0(x1)
        dut.u_imem.memory[4] = 32'h0000A183;

        // ADDI x4, x3, 1
        dut.u_imem.memory[5] = 32'h00118213;

        // JAL x0, 0
        dut.u_imem.memory[6] = 32'h0000006F;

        // -------------------------------------
        // Initial reset
        // -------------------------------------

        repeat (3) @(posedge clk);
        #1;
        reset = 1'b0;

        $display("Waiting for initial SRAM initialization...");

        // -------------------------------------
        // Wait for second byte of SW
        // -------------------------------------

        timeout = 0;

        while (!(
            dut.state == 3'd4 &&
            dut.u_sram_controller.state == 3'd3 &&
            dut.u_sram_controller.byte_index == 3'd1 &&
            dut.pc == 32'd12
        ) && timeout < 12000) begin

            @(negedge clk);
            timeout = timeout + 1;

        end

        #1;

        check(timeout < 12000,
              "CPU reached second byte of 32-bit SRAM store");

        if (timeout >= 12000) begin
            $display("ERROR: Timed out waiting for interrupted store.");
            $finish;
        end

        check(dut.sram_enable &&
              dut.sram_write_enable,
              "SRAM write operation is active");

        check(dut.u_sram.memory[256] == 8'h78,
              "First byte was written successfully");

        check(dut.u_sram.memory[257] == 8'h00,
              "Second byte has not yet been written");

        check(dut.u_sram.memory[258] == 8'h00,
              "Third byte is still zero");

        check(dut.u_sram.memory[259] == 8'h00,
              "Fourth byte is still zero");

        $display("\nPartial SRAM contents before reset:");
        $display("SRAM[256] = %02h", dut.u_sram.memory[256]);
        $display("SRAM[257] = %02h", dut.u_sram.memory[257]);
        $display("SRAM[258] = %02h", dut.u_sram.memory[258]);
        $display("SRAM[259] = %02h", dut.u_sram.memory[259]);

        // -------------------------------------
        // Interrupt the store
        // -------------------------------------

        $display("\nApplying reset during active SRAM write...");

        // We are already at a negative edge.
        // Assert reset immediately before the next positive edge.
        reset = 1'b1;

        // The SRAM sees the pre-reset WRITE_ISSUE
        // signals at this next rising edge.
        // Therefore, byte 1 may also be written.

        @(posedge clk);
        #1;

        check(dut.u_sram.memory[256] == 8'h78,
              "First byte remains written");

        check(dut.u_sram.memory[257] == 8'h56,
              "Second byte completes on reset sampling edge");

        check(dut.u_sram.memory[258] == 8'h00,
              "Third byte was not written");

        check(dut.u_sram.memory[259] == 8'h00,
              "Fourth byte was not written");

        // Hold reset for another clock edge.
        @(posedge clk);
        #1;

        check(dut.state == 3'd0,
              "CPU returned to INIT_REQ");

        check(dut.u_sram_controller.state == 3'd0,
              "Controller returned to IDLE");

        check(pc_out == 32'd0,
              "Program counter reset to zero");

        // -------------------------------------
        // Release reset and reinitialize SRAM
        // -------------------------------------

        $display("\nReleasing reset...");

        @(negedge clk);
        reset = 1'b0;

        $display("Waiting for SRAM initialization sweep...");

        timeout = 0;

        while (!(
            dut.state == 3'd3 &&
            dut.pc == 32'd0
        ) && timeout < 12000) begin

            @(negedge clk);
            timeout = timeout + 1;

        end

        #1;

        check(timeout < 12000,
              "SRAM initialization completed after interrupted write");

        if (timeout >= 12000) begin
            $display("ERROR: SRAM initialization timed out.");
            $finish;
        end

        // -------------------------------------
        // Verify partial data was cleared
        // -------------------------------------

        check(dut.u_sram.memory[256] == 8'h00,
              "Previously written first byte was cleared");

        check(dut.u_sram.memory[257] == 8'h00,
              "Partially written second byte was cleared");

        check(dut.u_sram.memory[258] == 8'h00,
              "Third byte remains cleared");

        check(dut.u_sram.memory[259] == 8'h00,
              "Fourth byte remains cleared");

        check(dut.u_sram_controller.state == 3'd0,
              "Controller is idle after reinitialization");

        // -------------------------------------
        // Verify CPU recovery
        // -------------------------------------

        $display("\nChecking CPU execution after recovery...");

        timeout = 0;

        while (dut.u_regfile.regs[4] != 32'h12345679 &&
               timeout < 1500) begin

            @(negedge clk);
            timeout = timeout + 1;

        end

        #1;

        check(timeout < 1500,
              "CPU resumed instruction execution");

        check(dut.u_regfile.regs[1] == 32'd256,
              "Recovered base address calculation");

        check(dut.u_regfile.regs[2] == 32'h12345678,
              "Recovered 32-bit source data");

        check(dut.u_regfile.regs[3] == 32'h12345678,
              "Recovered SRAM load");

        check(dut.u_regfile.regs[4] == 32'h12345679,
              "Recovered arithmetic operation");

        check(dut.u_sram.memory[256] == 8'h78,
              "Post-recovery SRAM byte 0");

        check(dut.u_sram.memory[257] == 8'h56,
              "Post-recovery SRAM byte 1");

        check(dut.u_sram.memory[258] == 8'h34,
              "Post-recovery SRAM byte 2");

        check(dut.u_sram.memory[259] == 8'h12,
              "Post-recovery SRAM byte 3");

        // -------------------------------------
        // Final report
        // -------------------------------------

        $display("\n======================================");
        $display("INTERRUPTED WRITE TEST SUMMARY");
        $display("======================================");

        $display("PASSED : %0d", passed);
        $display("FAILED : %0d", failed);

        if (failed == 0)
            $display("ALL INTERRUPTED WRITE TESTS PASSED!");
        else
            $display("INTERRUPTED WRITE TESTS FAILED!");

        $display("======================================\n");

        $finish;

    end

endmodule
