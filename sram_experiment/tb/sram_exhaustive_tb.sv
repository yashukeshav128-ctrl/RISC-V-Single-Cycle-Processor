`timescale 1ns/1ps

module sram_exhaustive_tb;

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
    integer pattern;
    integer timeout_count;

    logic [7:0] expected_data;
    logic [31:0] received_data;
    logic transaction_ok;

    // ----------------------------------
    // SRAM controller
    // ----------------------------------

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

    // ----------------------------------
    // SRAM model
    // ----------------------------------

    sram_1kb memory (
        .clk(clk),
        .enable(sram_enable),
        .write_enable(sram_write_enable),
        .address(sram_address),
        .write_data(sram_write_data),
        .read_data(sram_read_data)
    );

    // ----------------------------------
    // Clock
    // ----------------------------------

    always #5 clk = ~clk;

    // ----------------------------------
    // Transaction task
    // ----------------------------------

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

            result = 32'd0;
            success = 1'b0;
            cycles = 0;

            @(negedge clk);

            request = 1'b1;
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
                success = 1'b1;
            end

            @(negedge clk);

            request = 1'b0;
            mem_write = 1'b0;

            @(negedge clk);

        end

    endtask

    // ----------------------------------
    // Main test
    // ----------------------------------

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

        expected_data = 0;
        received_data = 0;
        transaction_ok = 0;

        $display("\n======================================");
        $display(" EXHAUSTIVE SRAM ADDRESS VERIFICATION");
        $display("======================================");

        repeat (3) @(negedge clk);

        reset = 0;

        // Four patterns across all 1024 addresses

        for (pattern = 0; pattern < 4; pattern = pattern + 1) begin

            $display("\nTesting pattern %0d...", pattern + 1);

            for (i = 0; i < 1024; i = i + 1) begin

                case (pattern)

                    0: expected_data = 8'h00;

                    1: expected_data = 8'hFF;

                    2: expected_data = i[7:0];

                    3: expected_data = ~i[7:0];

                    default: expected_data = 8'h00;

                endcase

                // Store byte

                memory_transaction(
                    1'b1,
                    3'b000,
                    i,
                    {24'd0, expected_data},
                    received_data,
                    transaction_ok
                );

                if (!transaction_ok) begin

                    $display(
                        "FAIL: Write timeout at address %0d",
                        i
                    );

                    fail_count = fail_count + 1;

                end

                else begin

                    // Read unsigned byte

                    memory_transaction(
                        1'b0,
                        3'b100,
                        i,
                        32'd0,
                        received_data,
                        transaction_ok
                    );

                    if (!transaction_ok) begin

                        $display(
                            "FAIL: Read timeout at address %0d",
                            i
                        );

                        fail_count = fail_count + 1;

                    end

                    else if (
                        received_data === {24'd0, expected_data}
                    ) begin

                        pass_count = pass_count + 1;

                    end

                    else begin

                        $display(
                            "FAIL: Pattern %0d Address %0d Expected=%h Actual=%h",
                            pattern + 1,
                            i,
                            expected_data,
                            received_data
                        );

                        fail_count = fail_count + 1;

                    end

                end

            end

            $display(
                "Pattern %0d completed.",
                pattern + 1
            );

        end

        // ----------------------------------
        // Final report
        // ----------------------------------

        $display("\n======================================");
        $display(" EXHAUSTIVE TEST SUMMARY");
        $display("======================================");

        $display("Expected checks: 4096");
        $display("Passed checks  : %0d", pass_count);
        $display("Failed checks  : %0d", fail_count);

        if (pass_count == 4096 && fail_count == 0)
            $display("ALL EXHAUSTIVE TESTS PASSED");
        else
            $display("EXHAUSTIVE TESTS FAILED");

        $display("======================================");

        $finish;

    end

endmodule
