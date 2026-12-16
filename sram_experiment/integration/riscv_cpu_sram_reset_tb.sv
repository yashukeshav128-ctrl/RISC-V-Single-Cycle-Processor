`timescale 1ns/1ps

module riscv_cpu_sram_reset_tb;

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

    // Test result checker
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

        $display("\n==================================");
        $display(" SRAM CPU RESET RECOVERY TEST");
        $display("==================================\n");

        // -----------------------------------------
        // Initialize instruction memory
        // -----------------------------------------

        for (i = 0; i < 256; i = i + 1)
            dut.u_imem.memory[i] = 32'h00000013;

        // ADDI x1, x0, 256
        dut.u_imem.memory[0] = 32'h10008093;

        // ADDI x2, x0, 90
        dut.u_imem.memory[1] = 32'h05A00113;

        // SW x2, 0(x1)
        dut.u_imem.memory[2] = 32'h0020A023;

        // LW x3, 0(x1)
        dut.u_imem.memory[3] = 32'h0000A183;

        // ADDI x4, x3, 1
        dut.u_imem.memory[4] = 32'h00118213;

        // JAL x0, 0
        dut.u_imem.memory[5] = 32'h0000006F;

        // -----------------------------------------
        // Release initial reset
        // -----------------------------------------

        repeat (3) @(posedge clk);
        #1;
        reset = 1'b0;

        $display("Waiting for initial SRAM initialization...");

        // -----------------------------------------
        // Wait for the active LOAD read
        // -----------------------------------------

        timeout = 0;

        while (!(
            dut.state == 3'd4 &&
            dut.u_sram_controller.state == 3'd1 &&
            dut.pc == 32'd12
        ) && timeout < 12000) begin

            @(negedge clk);
            timeout = timeout + 1;

        end

        #1;

        check(timeout < 12000,
              "CPU reached active SRAM read transaction");

        if (timeout >= 12000) begin
            $display("ERROR: Timed out waiting for SRAM read.");
            $finish;
        end

        check(dut.sram_enable &&
              !dut.sram_write_enable,
              "SRAM read operation is active");

        check(dut.u_sram.memory[256] == 8'h5A,
              "Previously stored SRAM data is present");

        check(dut.u_regfile.regs[3] == 32'd0,
              "Load destination has not been updated yet");

        // -----------------------------------------
        // Interrupt the read with reset
        // -----------------------------------------

        $display("\nApplying reset during active SRAM read...");

        @(negedge clk);
        reset = 1'b1;

        repeat (2) @(posedge clk);
        #1;

        check(dut.state == 3'd0,
              "CPU returned to INIT_REQ");

        check(dut.u_sram_controller.state == 3'd0,
              "SRAM controller returned to IDLE");

        check(pc_out == 32'd0,
              "Program counter reset to zero");

        check(dut.u_regfile.regs[3] == 32'd0,
              "Register file reset cleared interrupted load destination");

        // -----------------------------------------
        // Release reset and restart initialization
        // -----------------------------------------

        $display("\nReleasing reset...");
        @(negedge clk);
        reset = 1'b0;

        $display("Waiting for SRAM reinitialization...");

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
              "CPU completed SRAM reinitialization");

        if (timeout >= 12000) begin
            $display("ERROR: SRAM reinitialization timed out.");
            $finish;
        end

        check(dut.u_sram.memory[256] == 8'h00,
              "Previous SRAM data was cleared");

        check(dut.u_regfile.regs[3] == 32'd0,
              "Interrupted load did not write stale data");

        check(dut.u_sram_controller.state == 3'd0,
              "Controller is idle after initialization");

        // -----------------------------------------
        // Verify CPU execution after recovery
        // -----------------------------------------

        $display("\nChecking CPU execution after recovery...");

        timeout = 0;

        while (dut.u_regfile.regs[4] != 32'd91 &&
               timeout < 1000) begin

            @(negedge clk);
            timeout = timeout + 1;

        end

        #1;

        check(timeout < 1000,
              "CPU resumed instruction execution");

        check(dut.u_regfile.regs[1] == 32'd256,
              "Recovered ADDI x1 result");

        check(dut.u_regfile.regs[2] == 32'd90,
              "Recovered ADDI x2 result");

        check(dut.u_regfile.regs[3] == 32'd90,
              "Recovered LW result");

        check(dut.u_regfile.regs[4] == 32'd91,
              "Recovered arithmetic after SRAM load");

        check(dut.u_sram.memory[256] == 8'h5A,
              "SRAM store and load work after recovery");

        // -----------------------------------------
        // Final report
        // -----------------------------------------

        $display("\n==================================");
        $display("RESET RECOVERY TEST SUMMARY");
        $display("==================================");

        $display("PASSED : %0d", passed);
        $display("FAILED : %0d", failed);

        if (failed == 0)
            $display("ALL RESET RECOVERY TESTS PASSED!");
        else
            $display("RESET RECOVERY TESTS FAILED!");

        $display("==================================\n");

        $finish;

    end

endmodule
