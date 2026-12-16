`timescale 1ns/1ps

module data_memory_comparison_tb;

    logic clk;
    logic reset;

    // Common transaction inputs
    logic request;
    logic mem_read;
    logic mem_write;
    logic [2:0] funct3;
    logic [31:0] address;
    logic [31:0] write_data;

    // Original memory output
    logic [31:0] original_read_data;

    // SRAM controller output
    logic ready;
    logic [31:0] sram_read_data;

    // SRAM signals
    logic sram_enable;
    logic sram_write_enable;
    logic [9:0] sram_address;
    logic [7:0] sram_write_data;
    logic [7:0] sram_read_data_byte;

    integer pass_count;
    integer fail_count;
    integer i;

    // -----------------------------------------
    // Original data memory
    // -----------------------------------------

    data_memory original_memory (
        .clk(clk),
        .reset(reset),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .funct3(funct3),
        .address(address),
        .write_data(write_data),
        .read_data(original_read_data)
    );

    // -----------------------------------------
    // SRAM controller
    // -----------------------------------------

    sram_data_memory_controller controller (
        .clk(clk),
        .reset(reset),
        .request(request),
        .mem_write(mem_write),
        .funct3(funct3),
        .address(address),
        .write_data(write_data),
        .ready(ready),
        .read_data(sram_read_data),
        .sram_enable(sram_enable),
        .sram_write_enable(sram_write_enable),
        .sram_address(sram_address),
        .sram_write_data(sram_write_data),
        .sram_read_data(sram_read_data_byte)
    );

    // -----------------------------------------
    // SRAM model
    // -----------------------------------------

    sram_1kb sram_memory (
        .clk(clk),
        .enable(sram_enable),
        .write_enable(sram_write_enable),
        .address(sram_address),
        .write_data(sram_write_data),
        .read_data(sram_read_data_byte)
    );

    // -----------------------------------------
    // Clock
    // -----------------------------------------

    always #5 clk = ~clk;

    // -----------------------------------------
    // Store transaction
    // -----------------------------------------

    task automatic store_transaction(
        input logic [2:0] operation,
        input logic [31:0] addr,
        input logic [31:0] data
    );

        integer timeout_count;

        begin

            @(negedge clk);

            request    = 1'b1;
            mem_write  = 1'b1;
            mem_read   = 1'b0;
            funct3     = operation;
            address    = addr;
            write_data = data;

            timeout_count = 0;

            while (ready !== 1'b1 &&
                   timeout_count < 30) begin

                @(negedge clk);
                timeout_count = timeout_count + 1;

            end

            if (ready !== 1'b1) begin

                $display(
                    "FAIL: Store timeout at address %0d",
                    addr
                );

                fail_count = fail_count + 1;

            end

            request   = 1'b0;
            mem_write = 1'b0;

            @(negedge clk);

        end

    endtask

    // -----------------------------------------
    // Read and compare
    // -----------------------------------------

    task automatic read_and_compare(
        input logic [2:0] operation,
        input logic [31:0] addr,
        input string test_name
    );

        integer timeout_count;

        begin

            @(negedge clk);

            request    = 1'b1;
            mem_read   = 1'b1;
            mem_write  = 1'b0;
            funct3     = operation;
            address    = addr;
            write_data = 32'd0;

            timeout_count = 0;

            while (ready !== 1'b1 &&
                   timeout_count < 30) begin

                @(negedge clk);
                timeout_count = timeout_count + 1;

            end

            if (ready !== 1'b1) begin

                $display(
                    "FAIL: Read timeout - %s",
                    test_name
                );

                fail_count = fail_count + 1;

            end

            else if (
                original_read_data === sram_read_data
            ) begin

                $display(
                    "PASS: %s | Original=%h SRAM=%h",
                    test_name,
                    original_read_data,
                    sram_read_data
                );

                pass_count = pass_count + 1;

            end

            else begin

                $display(
                    "FAIL: %s | Original=%h SRAM=%h",
                    test_name,
                    original_read_data,
                    sram_read_data
                );

                fail_count = fail_count + 1;

            end

            request  = 1'b0;
            mem_read = 1'b0;

            @(negedge clk);

        end

    endtask

    // -----------------------------------------
    // Main test sequence
    // -----------------------------------------

    initial begin

        clk = 0;
        reset = 1;

        request = 0;
        mem_read = 0;
        mem_write = 0;

        funct3 = 0;
        address = 0;
        write_data = 0;

        pass_count = 0;
        fail_count = 0;

        $display("\n======================================");
        $display(" ORIGINAL vs SRAM MEMORY COMPARISON");
        $display("======================================");

        // -------------------------------------
        // STEP 1: Reset original memory/controller
        // -------------------------------------

        repeat (2) @(negedge clk);

        reset = 0;

        // -------------------------------------
        // STEP 2: Initialize entire SRAM to zero
        // -------------------------------------

        $display("\nInitializing SRAM...");

        for (i = 0; i < 1024; i = i + 1) begin

            store_transaction(
                3'b000,
                i,
                32'd0
            );

        end

        $display("SRAM initialization complete.");

        // -------------------------------------
        // TEST 1: SB and LB
        // -------------------------------------

        store_transaction(
            3'b000, 32'd10, 32'h000000AB
        );

        read_and_compare(
            3'b000, 32'd10,
            "SB + LB"
        );

        // -------------------------------------
        // TEST 2: SB and LBU
        // -------------------------------------

        read_and_compare(
            3'b100, 32'd10,
            "LBU"
        );

        // -------------------------------------
        // TEST 3: SH and LH
        // -------------------------------------

        store_transaction(
            3'b001, 32'd20, 32'h000080AB
        );

        read_and_compare(
            3'b001, 32'd20,
            "SH + LH"
        );

        // -------------------------------------
        // TEST 4: LHU
        // -------------------------------------

        read_and_compare(
            3'b101, 32'd20,
            "LHU"
        );

        // -------------------------------------
        // TEST 5: SW and LW
        // -------------------------------------

        store_transaction(
            3'b010, 32'd30, 32'h12345678
        );

        read_and_compare(
            3'b010, 32'd30,
            "SW + LW"
        );

        // -------------------------------------
        // TEST 6: Negative byte
        // -------------------------------------

        store_transaction(
            3'b000, 32'd40, 32'h000000F5
        );

        read_and_compare(
            3'b000, 32'd40,
            "Negative LB"
        );

        // -------------------------------------
        // TEST 7: Negative halfword
        // -------------------------------------

        store_transaction(
            3'b001, 32'd50, 32'h0000F123
        );

        read_and_compare(
            3'b001, 32'd50,
            "Negative LH"
        );

        // -------------------------------------
        // TEST 8: Unaligned word
        // -------------------------------------

        store_transaction(
            3'b010, 32'd101, 32'hAABBCCDD
        );

        read_and_compare(
            3'b010, 32'd101,
            "Unaligned LW"
        );

        // -------------------------------------
        // TEST 9: First memory location
        // -------------------------------------

        store_transaction(
            3'b010, 32'd0, 32'hCAFEBABE
        );

        read_and_compare(
            3'b010, 32'd0,
            "Address zero"
        );

        // -------------------------------------
        // TEST 10: Middle memory location
        // -------------------------------------

        store_transaction(
            3'b010, 32'd512, 32'hDEADBEEF
        );

        read_and_compare(
            3'b010, 32'd512,
            "Middle memory"
        );

        // -------------------------------------
        // TEST 11: Last valid word
        // -------------------------------------

        store_transaction(
            3'b010, 32'd1020, 32'h87654321
        );

        read_and_compare(
            3'b010, 32'd1020,
            "Last valid word"
        );

        // -------------------------------------
        // TEST 12: Last valid byte
        // -------------------------------------

        store_transaction(
            3'b000, 32'd1023, 32'h0000007E
        );

        read_and_compare(
            3'b100, 32'd1023,
            "Last valid byte"
        );

        // -------------------------------------
        // TEST 13: Invalid word read
        // -------------------------------------

        read_and_compare(
            3'b010, 32'd1023,
            "Invalid word boundary"
        );

        // -------------------------------------
        // TEST 14: Invalid halfword read
        // -------------------------------------

        read_and_compare(
            3'b001, 32'd1023,
            "Invalid halfword boundary"
        );

        // -------------------------------------
        // TEST 15: Invalid address
        // -------------------------------------

        read_and_compare(
            3'b010, 32'd1024,
            "Address 1024 rejection"
        );

        // -------------------------------------
        // TEST 16: High address bits
        // -------------------------------------

        read_and_compare(
            3'b010, 32'h80000000,
            "High address rejection"
        );

        // -------------------------------------
        // TEST 17: Partial write preservation
        // -------------------------------------

        store_transaction(
            3'b010, 32'd200, 32'h11223344
        );

        store_transaction(
            3'b000, 32'd201, 32'h000000AA
        );

        read_and_compare(
            3'b010, 32'd200,
            "SB neighbouring-byte preservation"
        );

        // -------------------------------------
        // TEST 18: Halfword partial write
        // -------------------------------------

        store_transaction(
            3'b001, 32'd202, 32'h0000BBCC
        );

        read_and_compare(
            3'b010, 32'd200,
            "SH neighbouring-byte preservation"
        );

        // -------------------------------------
        // TEST 19: Invalid store protection
        // -------------------------------------

        store_transaction(
            3'b010, 32'd1023, 32'hDEADBEEF
        );

        read_and_compare(
            3'b100, 32'd1023,
            "Invalid store protection"
        );

        // -------------------------------------
        // FINAL REPORT
        // -------------------------------------

        $display("\n======================================");
        $display(" COMPARISON TEST SUMMARY");
        $display("======================================");

        $display("Passed: %0d", pass_count);
        $display("Failed: %0d", fail_count);

        if (fail_count == 0)
            $display("ALL COMPARISON TESTS PASSED");
        else
            $display("COMPARISON TESTS FAILED");

        $display("======================================");

        $finish;

    end

endmodule
