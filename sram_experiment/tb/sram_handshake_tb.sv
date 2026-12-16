`timescale 1ns/1ps

module sram_handshake_tb;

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

    integer pass_count;
    integer fail_count;
    integer i;

    logic [31:0] result;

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
    // Result checking
    // --------------------------------

    task automatic check(
        input logic condition,
        input string test_name
    );

        begin

            if (condition === 1'b1) begin

                $display("PASS: %s", test_name);
                pass_count = pass_count + 1;

            end

            else begin

                $display("FAIL: %s", test_name);
                fail_count = fail_count + 1;

            end

        end

    endtask

    // --------------------------------
    // Wait for ready
    // --------------------------------

    task automatic wait_for_ready;

        integer cycles;

        begin

            cycles = 0;

            while (ready !== 1'b1 && cycles < 30) begin

                @(negedge clk);
                cycles = cycles + 1;

            end

            if (ready !== 1'b1) begin

                $display("ERROR: Ready timeout");
                fail_count = fail_count + 1;

            end

        end

    endtask

    // --------------------------------
    // Release request
    // --------------------------------

    task automatic release_request;

        begin

            @(negedge clk);

            request = 0;
            mem_write = 0;

            @(negedge clk);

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

        $display("\n====================================");
        $display(" SRAM HANDSHAKE VERIFICATION");
        $display("====================================");

        repeat (3) @(negedge clk);

        reset = 0;

        // Initialize SRAM to zero.

        for (i = 0; i < 1024; i = i + 1) begin
            memory.memory[i] = 8'd0;
        end

        // ====================================
        // TEST 1: Request acceptance
        // ====================================

        @(negedge clk);

        request = 1;
        mem_write = 1;
        funct3 = 3'b000;
        address = 32'd100;
        write_data = 32'h000000AA;

        @(negedge clk);

        check(
            ready === 1'b0,
            "Ready is LOW while write is in progress"
        );

        wait_for_ready();

        check(
            ready === 1'b1,
            "Controller asserts ready after write"
        );

        check(
            memory.memory[100] === 8'hAA,
            "First write completed correctly"
        );

        // ====================================
        // TEST 2: Hold request HIGH
        // ====================================

        repeat (5) begin

            @(negedge clk);

            check(
                ready === 1'b1,
                "Ready remains HIGH while request is held"
            );

        end

        check(
            memory.memory[100] === 8'hAA,
            "Held request does not duplicate or corrupt write"
        );

        // ====================================
        // TEST 3: Request release
        // ====================================

        release_request();

        check(
            ready === 1'b0,
            "Ready returns LOW after request release"
        );

        // ====================================
        // TEST 4: Back-to-back transaction
        // ====================================

        @(negedge clk);

        request = 1;
        mem_write = 1;
        funct3 = 3'b000;
        address = 32'd101;
        write_data = 32'h000000BB;

        wait_for_ready();

        check(
            memory.memory[101] === 8'hBB,
            "Second consecutive write completed"
        );

        release_request();

        // ====================================
        // TEST 5: Read transaction
        // ====================================

        @(negedge clk);

        request = 1;
        mem_write = 0;
        funct3 = 3'b100;
        address = 32'd100;
        write_data = 0;

        wait_for_ready();

        check(
            read_data === 32'h000000AA,
            "Read response contains correct data"
        );

        check(
            ready === 1'b1,
            "Ready is HIGH during read response"
        );

        release_request();

        // ====================================
        // TEST 6: Reset during active read
        // ====================================

        @(negedge clk);

        request = 1;
        mem_write = 0;
        funct3 = 3'b010;
        address = 32'd100;
        write_data = 0;

        // Allow request to be accepted.

        @(negedge clk);

        reset = 1;

        @(negedge clk);

        check(
            ready === 1'b0,
            "Reset clears active controller response"
        );

        request = 0;
        reset = 0;

        @(negedge clk);

        check(
            ready === 1'b0,
            "Controller returns to IDLE after reset"
        );

        // ====================================
        // TEST 7: New request after reset
        // ====================================

        @(negedge clk);

        request = 1;
        mem_write = 0;
        funct3 = 3'b100;
        address = 32'd101;

        wait_for_ready();

        check(
            read_data === 32'h000000BB,
            "New request succeeds after reset"
        );

        release_request();

        // ====================================
        // FINAL REPORT
        // ====================================

        $display("\n====================================");
        $display(" HANDSHAKE TEST SUMMARY");
        $display("====================================");

        $display("Passed: %0d", pass_count);
        $display("Failed: %0d", fail_count);

        if (fail_count == 0)
            $display("ALL HANDSHAKE TESTS PASSED");
        else
            $display("HANDSHAKE TESTS FAILED");

        $display("====================================");

        $finish;

    end

endmodule
