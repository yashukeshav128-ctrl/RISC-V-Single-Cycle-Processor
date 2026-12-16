`timescale 1ns/1ps

module sram_corner_case_tb;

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
    integer timeout_count;

    // ----------------------------------------
    // SRAM MODEL
    // ----------------------------------------

    sram_1kb u_sram (
        .clk(clk),
        .enable(sram_enable),
        .write_enable(sram_write_enable),
        .address(sram_address),
        .write_data(sram_write_data),
        .read_data(sram_read_data)
    );

    // ----------------------------------------
    // SRAM CONTROLLER
    // ----------------------------------------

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

    // ----------------------------------------
    // CLOCK
    // ----------------------------------------

    initial clk = 0;
    always #5 clk = ~clk;

    // ----------------------------------------
    // CHECK TASK
    // ----------------------------------------

    task check_result;

        input [255:0] test_name;
        input [31:0] expected;
        input [31:0] actual;

        begin

            total_tests = total_tests + 1;

            if (expected === actual) begin

                $display("PASS: %0s", test_name);
                passed = passed + 1;

            end
            else begin

                $display("FAIL: %0s", test_name);
                $display("Expected = %h Actual = %h",
                         expected, actual);

                failed = failed + 1;

            end

        end

    endtask

    // ----------------------------------------
    // TRANSACTION TASK
    // ----------------------------------------

    task transact;

        input write_operation;
        input [2:0] operation;
        input [31:0] addr;
        input [31:0] data;
        input [31:0] expected;
        input check_read;

        integer timeout;

        begin

            @(negedge clk);

            request = 1'b1;
            mem_write = write_operation;
            funct3 = operation;
            address = addr;
            write_data = data;

            timeout = 0;

            // Wait for controller response

            while ((ready !== 1'b1) && timeout < 100) begin

                @(posedge clk);
                timeout = timeout + 1;

            end

            if (timeout >= 100) begin

                $display(
                    "FAIL: Transaction timeout at address %h",
                    addr
                );

                failed = failed + 1;
                total_tests = total_tests + 1;

            end
            else begin

                if (check_read) begin

                    check_result(
                        "Read data verification",
                        expected,
                        read_data
                    );

                end

            end

            @(negedge clk);

            request = 1'b0;

            timeout = 0;

            while ((ready !== 1'b0) && timeout < 100) begin

                @(posedge clk);
                timeout = timeout + 1;

            end

            if (timeout >= 100) begin

                $display("FAIL: Controller did not release ready");

                failed = failed + 1;
                total_tests = total_tests + 1;

            end

        end

    endtask

    // ----------------------------------------
    // MAIN TEST
    // ----------------------------------------

    initial begin

        reset = 1'b1;

        request = 1'b0;
        mem_write = 1'b0;
        funct3 = 3'b000;
        address = 0;
        write_data = 0;

        passed = 0;
        failed = 0;
        total_tests = 0;

        repeat (3) @(posedge clk);

        @(negedge clk);
        reset = 1'b0;

        // ====================================
        // TEST 1: FIRST MEMORY ADDRESS
        // ====================================

        $display("\nTEST 1: FIRST MEMORY ADDRESS");

        transact(
            1'b1, 3'b000,
            32'd0, 32'h000000AB,
            32'b0, 1'b0
        );

        transact(
            1'b0, 3'b100,
            32'd0, 32'b0,
            32'h000000AB, 1'b1
        );

        // ====================================
        // TEST 2: LAST VALID BYTE
        // ====================================

        $display("\nTEST 2: LAST VALID BYTE");

        transact(
            1'b1, 3'b000,
            32'd1023, 32'h000000CD,
            32'b0, 1'b0
        );

        transact(
            1'b0, 3'b100,
            32'd1023, 32'b0,
            32'h000000CD, 1'b1
        );

        // ====================================
        // TEST 3: LAST VALID HALFWORD
        // ====================================

        $display("\nTEST 3: LAST VALID HALFWORD");

        transact(
            1'b1, 3'b001,
            32'd1022, 32'h0000ABCD,
            32'b0, 1'b0
        );

        transact(
            1'b0, 3'b101,
            32'd1022, 32'b0,
            32'h0000ABCD, 1'b1
        );

        // ====================================
        // TEST 4: LAST VALID WORD
        // ====================================

        $display("\nTEST 4: LAST VALID WORD");

        transact(
            1'b1, 3'b010,
            32'd1020, 32'h12345678,
            32'b0, 1'b0
        );

        transact(
            1'b0, 3'b010,
            32'd1020, 32'b0,
            32'h12345678, 1'b1
        );

        // ====================================
        // TEST 5: INVALID HALFWORD BOUNDARY
        // ====================================

        $display("\nTEST 5: INVALID HALFWORD BOUNDARY");

        // Preserve the final byte.

        transact(
            1'b1, 3'b000,
            32'd1023, 32'h0000005A,
            32'b0, 1'b0
        );

        // Halfword at 1023 crosses the boundary.
        // Controller should ignore this store.

        transact(
            1'b1, 3'b001,
            32'd1023, 32'h0000FFFF,
            32'b0, 1'b0
        );

        // Verify final byte remains unchanged.

        transact(
            1'b0, 3'b100,
            32'd1023, 32'b0,
            32'h0000005A, 1'b1
        );

        // ====================================
        // TEST 6: INVALID WORD BOUNDARY
        // ====================================

        $display("\nTEST 6: INVALID WORD BOUNDARY");

        // Word at 1022 crosses memory boundary.

        transact(
            1'b1, 3'b010,
            32'd1022, 32'hFFFFFFFF,
            32'b0, 1'b0
        );

        // Verify final byte remains unchanged.

        transact(
            1'b0, 3'b100,
            32'd1023, 32'b0,
            32'h0000005A, 1'b1
        );

        // ====================================
        // TEST 7: ADDRESS OUTSIDE MEMORY
        // ====================================

        $display("\nTEST 7: ADDRESS OUTSIDE MEMORY");

        transact(
            1'b1, 3'b000,
            32'd1024, 32'h000000AA,
            32'b0, 1'b0
        );

        transact(
            1'b0, 3'b100,
            32'd1024, 32'b0,
            32'h00000000, 1'b1
        );

        // ====================================
        // TEST 8: INVALID FUNCT3
        // ====================================

        $display("\nTEST 8: INVALID FUNCT3");

        // Invalid load encoding.

        transact(
            1'b0, 3'b011,
            32'd100, 32'b0,
            32'h00000000, 1'b1
        );

        // Invalid store encoding.

        transact(
            1'b1, 3'b011,
            32'd100, 32'hFFFFFFFF,
            32'b0, 1'b0
        );

        // ====================================
        // TEST 9: BACK-TO-BACK WIDTHS
        // ====================================

        $display("\nTEST 9: BACK-TO-BACK WIDTHS");

        // Byte

        transact(
            1'b1, 3'b000,
            32'd200, 32'h000000AA,
            32'b0, 1'b0
        );

        transact(
            1'b0, 3'b100,
            32'd200, 32'b0,
            32'h000000AA, 1'b1
        );

        // Halfword

        transact(
            1'b1, 3'b001,
            32'd202, 32'h0000ABCD,
            32'b0, 1'b0
        );

        transact(
            1'b0, 3'b101,
            32'd202, 32'b0,
            32'h0000ABCD, 1'b1
        );

        // Word

        transact(
            1'b1, 3'b010,
            32'd204, 32'h89ABCDEF,
            32'b0, 1'b0
        );

        transact(
            1'b0, 3'b010,
            32'd204, 32'b0,
            32'h89ABCDEF, 1'b1
        );

        // ====================================
        // FINAL REPORT
        // ====================================

        $display("\n====================================");
        $display(" SRAM CORNER-CASE TEST REPORT");
        $display("====================================");

        $display("Total tests  : %0d", total_tests);
        $display("Passed       : %0d", passed);
        $display("Failed       : %0d", failed);

        $display("====================================");

        if (failed == 0) begin

            $display("\nALL CORNER-CASE TESTS PASSED!");

        end
        else begin

            $display("\nCORNER-CASE TESTS FAILED!");

        end

        $finish;

    end

endmodule

