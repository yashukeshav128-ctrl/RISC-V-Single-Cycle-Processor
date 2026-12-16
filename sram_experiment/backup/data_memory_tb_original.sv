`timescale 1ns/1ps

module data_memory_tb;

    logic clk = 0;
    logic reset = 1;
    logic mem_read = 0;
    logic mem_write = 0;
    logic [2:0] funct3 = 3'b000;
    logic [31:0] address = 32'h80;
    logic [31:0] write_data = 32'd0;
    logic [31:0] read_data;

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

    // Write one value to memory on a rising clock edge.
    task automatic store(
        input logic [2:0] operation,
        input logic [31:0] addr,
        input logic [31:0] value
    );
        begin
            @(negedge clk);
            address   = addr;
            write_data = value;
            funct3    = operation;
            mem_write = 1;
            mem_read  = 0;

            @(negedge clk);
            mem_write = 0;
        end
    endtask

    // Check a memory read against its expected value.
    task automatic load_check(
        input logic [2:0] operation,
        input logic [31:0] addr,
        input logic [31:0] expected,
        input string test_name
    );
        begin
            @(negedge clk);
            address  = addr;
            funct3   = operation;
            mem_read = 1;
            mem_write = 0;

            #1;

            if (read_data !== expected) begin
                $display(
                    "FAIL: %s | address=%h expected=%h actual=%h",
                    test_name, addr, expected, read_data
                );
                $fatal(1, "Data memory verification failed");
            end
            else begin
                $display(
                    "PASS: %s | address=%h data=%h",
                    test_name, addr, read_data
                );
            end

            mem_read = 0;
        end
    endtask

    initial begin
        $display("======================================");
        $display("Starting Data Memory Verification");
        $display("======================================");

        // Reset memory.
        repeat (2) @(negedge clk);
        reset = 0;

        // ------------------------------------------------
        // Test 1: Store byte and signed/unsigned byte loads
        // ------------------------------------------------
        store(3'b000, 32'h80, 32'h000000AB);

        load_check(3'b000, 32'h80, 32'hFFFFFFAB, "LB sign extension");
        load_check(3'b100, 32'h80, 32'h000000AB, "LBU zero extension");

        // ------------------------------------------------
        // Test 2: Store halfword and signed/unsigned loads
        // ------------------------------------------------
        store(3'b001, 32'h84, 32'h000080AB);

        load_check(3'b001, 32'h84, 32'hFFFF80AB, "LH sign extension");
        load_check(3'b101, 32'h84, 32'h000080AB, "LHU zero extension");

        // ------------------------------------------------
        // Test 3: Store word and load it back
        // ------------------------------------------------
        store(3'b010, 32'h88, 32'h12345678);

        load_check(3'b010, 32'h88, 32'h12345678, "LW word read");

        // ------------------------------------------------
        // Test 4: Check little-endian byte ordering
        // ------------------------------------------------
        load_check(3'b100, 32'h88, 32'h00000078, "Byte 0");
        load_check(3'b100, 32'h89, 32'h00000056, "Byte 1");
        load_check(3'b100, 32'h8A, 32'h00000034, "Byte 2");
        load_check(3'b100, 32'h8B, 32'h00000012, "Byte 3");

        // ------------------------------------------------
        // Test 5: Confirm the memory output is zero
        // when reading while mem_read is disabled.
        // ------------------------------------------------
        @(negedge clk);
        address = 32'h88;
        funct3 = 3'b010;
        mem_read = 0;
        #1;

        if (read_data !== 32'd0)
            $fatal(1, "FAIL: read_data should be zero when mem_read=0");

        $display("PASS: Read disabled");

        // ------------------------------------------------
        // Test 6: Check an address near the upper boundary
        // ------------------------------------------------
        store(3'b000, 32'd1023, 32'h0000005A);
        load_check(3'b100, 32'd1023, 32'h0000005A, "Last valid byte");

        $display("======================================");
        $display("ALL DATA MEMORY TESTS PASSED");
        $display("======================================");

        $finish;
    end

endmodule
