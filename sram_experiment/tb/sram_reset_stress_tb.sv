`timescale 1ns/1ps

module sram_reset_stress_tb;

    logic clk;
    logic reset;

    logic request;
    logic mem_write;
    logic [2:0] funct3;
    logic [31:0] address;
    logic [31:0] write_data;

    logic ready;
    logic [31:0] read_data;

    logic sram_enable;
    logic sram_write_enable;
    logic [9:0] sram_address;
    logic [7:0] sram_write_data;
    logic [7:0] sram_read_data;

    integer passed;
    integer failed;
    integer total_tests;

    integer timeout;
    integer i;

    // -----------------------------------------
    // SRAM MODEL
    // -----------------------------------------

    sram_1kb u_sram (
        .clk(clk),
        .enable(sram_enable),
        .write_enable(sram_write_enable),
        .address(sram_address),
        .write_data(sram_write_data),
        .read_data(sram_read_data)
    );

    // -----------------------------------------
    // SRAM CONTROLLER
    // -----------------------------------------

    sram_data_memory_controller u_controller (
        .clk(clk),
        .reset(reset),
        .request(request),
        .mem_write(mem_write),
        .funct3(funct3),
        .address(address),
        .write_data(write_data),
        .ready(ready),
        .read_data(read_data),
        .sram_enable(sram_enable),
        .sram_write_enable(sram_write_enable),
        .sram_address(sram_address),
        .sram_write_data(sram_write_data),
        .sram_read_data(sram_read_data)
    );

    // -----------------------------------------
    // CLOCK
    // -----------------------------------------

    initial clk = 0;
    always #5 clk = ~clk;

    // -----------------------------------------
    // CHECK TASK
    // -----------------------------------------

    task check_result;

        input [255:0] test_name;
        input condition;

        begin

            total_tests = total_tests + 1;

            if (condition === 1'b1) begin

                $display("PASS: %0s", test_name);
                passed = passed + 1;

            end
            else begin

                $display("FAIL: %0s", test_name);
                failed = failed + 1;

            end

        end

    endtask

    // -----------------------------------------
    // NORMAL TRANSACTION
    // -----------------------------------------

    task transact;

        input write_operation;
        input [2:0] operation;
        input [31:0] addr;
        input [31:0] data;
        input [31:0] expected;
        input check_read;

        integer local_timeout;

        begin

            @(negedge clk);

            request = 1;
            mem_write = write_operation;
            funct3 = operation;
            address = addr;
            write_data = data;

            local_timeout = 0;

            while ((ready !== 1'b1) &&
                   local_timeout < 100) begin

                @(posedge clk);
                local_timeout = local_timeout + 1;

            end

            if (local_timeout >= 100) begin

                check_result("Transaction completed", 0);

            end
            else begin

                if (check_read) begin

                    check_result(
                        "Read data matches expected value",
                        read_data === expected
                    );

                end

            end

            @(negedge clk);
            request = 0;

            local_timeout = 0;

            while ((ready !== 1'b0) &&
                   local_timeout < 100) begin

                @(posedge clk);
                local_timeout = local_timeout + 1;

            end

            check_result(
                "Controller returned to IDLE",
                ready === 1'b0
            );

        end

    endtask

    // -----------------------------------------
    // RESET DURING SELECTED CONTROLLER STATE
    //
    // Controller state encoding:
    // IDLE         = 0
    // READ_ISSUE   = 1
    // READ_CAPTURE = 2
    // WRITE_ISSUE  = 3
    // RESPONSE     = 4
    // -----------------------------------------

    task reset_during_state;

        input integer target_state;
        input write_operation;
        input [2:0] operation;
        input [31:0] addr;
        input [31:0] data;

        integer local_timeout;
        reg state_found;

        begin

            $display(
                "\nRequesting reset during controller state %0d",
                target_state
            );

            @(negedge clk);

            request = 1;
            mem_write = write_operation;
            funct3 = operation;
            address = addr;
            write_data = data;

            local_timeout = 0;
            state_found = 0;

            while (local_timeout < 100 &&
                   state_found == 0) begin

                @(posedge clk);
                #1;

                if (u_controller.state == target_state)
                    state_found = 1;

                local_timeout = local_timeout + 1;

            end

            if (state_found == 0) begin

                check_result(
                    "Target controller state reached",
                    0
                );

                @(negedge clk);
                request = 0;

            end
            else begin

                check_result(
                    "Target controller state reached",
                    1
                );

                // Assert reset at a safe clock phase.

                @(negedge clk);

                reset = 1;
                request = 0;

                repeat (2) @(posedge clk);

                @(negedge clk);

                reset = 0;

                // Allow controller to settle.

                repeat (2) @(posedge clk);

                #1;

                check_result(
                    "Controller returned to IDLE after reset",
                    u_controller.state == 0
                );

                check_result(
                    "Ready is low after reset",
                    ready === 1'b0
                );

                // Recovery transaction:
                // Write a known value, then read it.

                transact(
                    1'b1,
                    3'b010,
                    32'd400,
                    32'hA5B6C7D8,
                    32'b0,
                    1'b0
                );

                transact(
                    1'b0,
                    3'b010,
                    32'd400,
                    32'b0,
                    32'hA5B6C7D8,
                    1'b1
                );

            end

        end

    endtask

    // -----------------------------------------
    // MAIN TEST
    // -----------------------------------------

    initial begin

        reset = 1;

        request = 0;
        mem_write = 0;
        funct3 = 0;
        address = 0;
        write_data = 0;

        passed = 0;
        failed = 0;
        total_tests = 0;

        // Initial reset

        repeat (3) @(posedge clk);

        @(negedge clk);
        reset = 0;

        // =====================================
        // TEST 1: RESET WHILE IDLE
        // =====================================

        $display("\nTEST 1: RESET WHILE IDLE");

        @(negedge clk);
        reset = 1;

        repeat (2) @(posedge clk);

        @(negedge clk);
        reset = 0;

        #1;

        check_result(
            "Controller remains IDLE",
            u_controller.state == 0
        );

        check_result(
            "Ready remains low",
            ready === 1'b0
        );

        // =====================================
        // TEST 2: RESET DURING READ_ISSUE
        // =====================================

        $display("\nTEST 2: RESET DURING READ_ISSUE");

        reset_during_state(
            1,
            1'b0,
            3'b010,
            32'd400,
            32'b0
        );

        // =====================================
        // TEST 3: RESET DURING READ_CAPTURE
        // =====================================

        $display("\nTEST 3: RESET DURING READ_CAPTURE");

        reset_during_state(
            2,
            1'b0,
            3'b010,
            32'd400,
            32'b0
        );

        // =====================================
        // TEST 4: RESET DURING WRITE_ISSUE
        // =====================================

        $display("\nTEST 4: RESET DURING WRITE_ISSUE");

        reset_during_state(
            3,
            1'b1,
            3'b010,
            32'd500,
            32'h12345678
        );

        // =====================================
        // TEST 5: RESET DURING RESPONSE
        // =====================================

        $display("\nTEST 5: RESET DURING RESPONSE");

        reset_during_state(
            4,
            1'b0,
            3'b010,
            32'd400,
            32'b0
        );

        // =====================================
        // FINAL REPORT
        // =====================================

        $display("\n======================================");
        $display(" SRAM RESET-STRESS TEST REPORT");
        $display("======================================");

        $display("Total checks : %0d", total_tests);
        $display("Passed       : %0d", passed);
        $display("Failed       : %0d", failed);

        $display("======================================");

        if (failed == 0) begin

            $display("\nALL RESET-STRESS TESTS PASSED!");

        end
        else begin

            $display("\nRESET-STRESS TESTS FAILED!");

        end

        $finish;

    end

endmodule
