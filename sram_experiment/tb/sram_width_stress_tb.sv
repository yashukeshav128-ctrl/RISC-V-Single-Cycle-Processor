`timescale 1ns/1ps

module sram_width_stress_tb;

    logic clk, reset;
    logic request, mem_write;
    logic [2:0] funct3;
    logic [31:0] address, write_data;

    logic ready;
    logic [31:0] read_data;

    logic sram_enable, sram_write_enable;
    logic [9:0] sram_address;
    logic [7:0] sram_write_data, sram_read_data;

    integer pass_count, fail_count;
    integer i;
    integer timeout_count;

    logic [31:0] result;
    logic success;
    logic [31:0] expected;

    // --------------------------------
    // SRAM controller
    // --------------------------------

    sram_data_memory_controller controller (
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

    // --------------------------------
    // SRAM model
    // --------------------------------

    sram_1kb memory (
        .clk(clk),
        .enable(sram_enable),
        .write_enable(sram_write_enable),
        .address(sram_address),
        .write_data(sram_write_data),
        .read_data(sram_read_data)
    );

    // --------------------------------
    // Clock
    // --------------------------------

    always #5 clk = ~clk;

    // --------------------------------
    // Memory transaction
    // --------------------------------

    task automatic memory_transaction(
        input logic write_enable,
        input logic [2:0] operation,
        input logic [31:0] addr,
        input logic [31:0] data,
        output logic [31:0] result,
        output logic success
    );

        integer cycles;

        begin
            result = 0;
            success = 0;
            cycles = 0;

            @(negedge clk);

            request = 1;
            mem_write = write_enable;
            funct3 = operation;
            address = addr;
            write_data = data;

            while (ready !== 1'b1 && cycles < 30) begin
                @(negedge clk);
                cycles = cycles + 1;
            end

            if (ready === 1'b1) begin
                result = read_data;
                success = 1;
            end

            @(negedge clk);

            request = 0;
            mem_write = 0;

            @(negedge clk);
        end

    endtask

    // --------------------------------
    // Check result
    // --------------------------------

    task automatic check_result(
        input logic [31:0] actual,
        input logic [31:0] expected_value,
        input string test_name
    );

        begin
            if (actual === expected_value) begin
                pass_count = pass_count + 1;
            end
            else begin
                fail_count = fail_count + 1;

                $display(
                    "FAIL: %s | Expected=%h Actual=%h",
                    test_name,
                    expected_value,
                    actual
                );
            end
        end

    endtask

    // --------------------------------
    // Main test
    // --------------------------------

    initial begin

        clk = 0;
        reset = 1;

        request = 0;
        mem_write = 0;
        funct3 = 0;
        address = 0;
        write_data = 0;

        pass_count = 0;
        fail_count = 0;

        result = 0;
        success = 0;
        expected = 0;

        $display("\n====================================");
        $display(" HALFWORD AND WORD STRESS TEST");
        $display("====================================");

        repeat (3) @(negedge clk);
        reset = 0;

        // Initialize SRAM to zero.

        $display("\nInitializing SRAM...");

        for (i = 0; i < 1024; i = i + 1) begin

            memory_transaction(
                1'b1,
                3'b000,
                i,
                32'd0,
                result,
                success
            );

            if (!success) begin
                $display("Initialization timeout at %0d", i);
                $finish;
            end

        end

        $display("SRAM initialization completed.");

        // ====================================
        // TEST 1: HALFWORD STRESS
        // ====================================

        $display("\nTesting all valid halfword addresses...");

        for (i = 0; i <= 1022; i = i + 1) begin

            expected = {
                16'h0000,
                i[7:0],
                ~i[7:0]
            };

            // Store halfword

            memory_transaction(
                1'b1,
                3'b001,
                i,
                expected,
                result,
                success
            );

            if (!success) begin
                fail_count = fail_count + 1;
                $display("Halfword write timeout: %0d", i);
            end
            else begin

                // Load unsigned halfword

                memory_transaction(
                    1'b0,
                    3'b101,
                    i,
                    32'd0,
                    result,
                    success
                );

                if (!success) begin
                    fail_count = fail_count + 1;
                    $display("Halfword read timeout: %0d", i);
                end
                else begin
                    check_result(
                        result,
                        expected,
                        "Halfword stress"
                    );
                end

            end

        end

        // ====================================
        // TEST 2: WORD STRESS
        // ====================================

        $display("\nTesting all valid word addresses...");

        for (i = 0; i <= 1020; i = i + 1) begin

            expected = {
                8'hA5,
                i[7:0],
                ~i[7:0],
                8'h5A
            };

            // Store word

            memory_transaction(
                1'b1,
                3'b010,
                i,
                expected,
                result,
                success
            );

            if (!success) begin
                fail_count = fail_count + 1;
                $display("Word write timeout: %0d", i);
            end
            else begin

                // Load word

                memory_transaction(
                    1'b0,
                    3'b010,
                    i,
                    32'd0,
                    result,
                    success
                );

                if (!success) begin
                    fail_count = fail_count + 1;
                    $display("Word read timeout: %0d", i);
                end
                else begin
                    check_result(
                        result,
                        expected,
                        "Word stress"
                    );
                end

            end

        end

        // ====================================
        // TEST 3: INVALID HALFWORD
        // ====================================

        $display("\nTesting invalid halfword boundary...");

        memory_transaction(
            1'b0,
            3'b101,
            32'd1023,
            32'd0,
            result,
            success
        );

        if (success)
            check_result(result, 32'd0, "Invalid halfword");
        else
            fail_count = fail_count + 1;

        // ====================================
        // TEST 4: INVALID WORD
        // ====================================

        $display("\nTesting invalid word boundaries...");

        for (i = 1021; i <= 1023; i = i + 1) begin

            memory_transaction(
                1'b0,
                3'b010,
                i,
                32'd0,
                result,
                success
            );

            if (success)
                check_result(result, 32'd0, "Invalid word");
            else
                fail_count = fail_count + 1;

        end

        // ====================================
        // FINAL REPORT
        // ====================================

        $display("\n====================================");
        $display(" WIDTH STRESS TEST SUMMARY");
        $display("====================================");

        $display("Expected checks: 2048");
        $display("Passed: %0d", pass_count);
        $display("Failed: %0d", fail_count);

        if (fail_count == 0 && pass_count == 2048)
            $display("ALL WIDTH STRESS TESTS PASSED");
        else
            $display("WIDTH STRESS TEST FAILED");

        $display("====================================");

        $finish;

    end

endmodule
