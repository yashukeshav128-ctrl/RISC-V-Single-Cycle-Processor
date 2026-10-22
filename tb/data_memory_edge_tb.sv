`timescale 1ns/1ps

module data_memory_edge_tb;

    logic clk = 0;
    logic reset = 1;
    logic mem_read = 0;
    logic mem_write = 0;
    logic [2:0] funct3 = 0;
    logic [31:0] address = 0;
    logic [31:0] write_data = 0;
    logic [31:0] read_data;

    integer passed = 0;
    integer failed = 0;

    data_memory dut (
        .clk(clk),
        .reset(reset),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .funct3(funct3),
        .address(address),
        .write_data(write_data),
        .read_data(read_data)
    );

    always #5 clk = ~clk;

    task automatic store(
        input logic [2:0] op,
        input logic [31:0] addr,
        input logic [31:0] value
    );
    begin
        @(negedge clk);
        funct3 = op;
        address = addr;
        write_data = value;
        mem_write = 1;
        mem_read = 0;

        @(negedge clk);
        mem_write = 0;
    end
    endtask

    task automatic check_read(
        input logic [2:0] op,
        input logic [31:0] addr,
        input logic [31:0] expected,
        input string label_text
    );
    begin
        @(negedge clk);
        funct3 = op;
        address = addr;
        mem_read = 1;
        mem_write = 0;
        #1;

        if (read_data === expected) begin
            $display("PASS: %s expected=%h actual=%h",
                     label_text, expected, read_data);
            passed = passed + 1;
        end else begin
            $display("FAIL: %s expected=%h actual=%h",
                     label_text, expected, read_data);
            failed = failed + 1;
        end

        mem_read = 0;
    end
    endtask

    initial begin
        repeat (2) @(negedge clk);
        reset = 0;

        // Test 1: Overlapping stores.
        store(3'b010, 32'd100, 32'h12345678);
        store(3'b000, 32'd101, 32'h000000AA);

        check_read(3'b010, 32'd100,
                   32'h1234AA78, "Overlapping SB preserves other bytes");

        // Test 2: Highest valid halfword address.
        store(3'b001, 32'd1022, 32'h0000BEEF);

        check_read(3'b101, 32'd1022,
                   32'h0000BEEF, "LHU at address 1022");

        // Test 3: Highest valid word address.
        store(3'b010, 32'd1020, 32'h89ABCDEF);

        check_read(3'b010, 32'd1020,
                   32'h89ABCDEF, "LW at address 1020");

        // Test 4: Out-of-range reads return zero.
        check_read(3'b100, 32'd1024,
                   32'h00000000, "Out-of-range LBU");

        // Test 5: Invalid word store must not corrupt valid memory.
        store(3'b010, 32'd1021, 32'hFFFFFFFF);

        check_read(3'b010, 32'd1020,
                   32'h89ABCDEF, "Invalid SW preserves final valid word");

        // Test 6: Invalid halfword store must not corrupt valid memory.
        store(3'b001, 32'd1023, 32'h00001234);

        check_read(3'b010, 32'd1020,
                   32'h89ABCDEF, "Invalid SH preserves final valid word");

        $display("----------------------------------------");
        $display("DATA MEMORY EDGE SUMMARY: %0d passed, %0d failed",
                 passed, failed);

        if (failed == 0)
            $display("DATA MEMORY EDGE TESTS PASSED");
        else
            $display("DATA MEMORY EDGE TESTS FAILED");

        $finish;
    end

endmodule
