`timescale 1ns/1ps

module sram_1kb_tb;

    logic clk;
    logic enable;
    logic write_enable;
    logic [9:0] address;
    logic [7:0] write_data;
    logic [7:0] read_data;

    // Instantiate SRAM
    sram_1kb uut (
        .clk(clk),
        .enable(enable),
        .write_enable(write_enable),
        .address(address),
        .write_data(write_data),
        .read_data(read_data)
    );

    // Clock generation
    always #5 clk = ~clk;

    initial begin

        clk = 0;
        enable = 0;
        write_enable = 0;
        address = 0;
        write_data = 0;

        $display("\n===== SRAM TEST STARTED =====");

        // Test 1: Write data to address 0
        @(negedge clk);
        enable = 1;
        write_enable = 1;
        address = 10'd0;
        write_data = 8'hA5;

        @(posedge clk);
        #1;
        $display("TEST 1: Write A5 to address 0");

        // Test 2: Read address 0
        @(negedge clk);
        write_enable = 0;
        address = 10'd0;

        @(posedge clk);
        #1;

        if (read_data == 8'hA5)
            $display("TEST 2 PASSED: Read A5");
        else
            $display("TEST 2 FAILED: Expected A5, Got %h", read_data);

        // Test 3: Write and read another address
        @(negedge clk);
        write_enable = 1;
        address = 10'd100;
        write_data = 8'h3C;

        @(posedge clk);

        @(negedge clk);
        write_enable = 0;
        address = 10'd100;

        @(posedge clk);
        #1;

        if (read_data == 8'h3C)
            $display("TEST 3 PASSED: Read 3C from address 100");
        else
            $display("TEST 3 FAILED: Got %h", read_data);

        // Test 4: Last valid memory address
        @(negedge clk);
        write_enable = 1;
        address = 10'd1023;
        write_data = 8'h7E;

        @(posedge clk);

        @(negedge clk);
        write_enable = 0;

        @(posedge clk);
        #1;

        if (read_data == 8'h7E)
            $display("TEST 4 PASSED: Address 1023");
        else
            $display("TEST 4 FAILED: Got %h", read_data);

        // Test 5: Disabled memory should hold output
        @(negedge clk);
        enable = 0;
        address = 10'd0;

        @(posedge clk);
        #1;

        if (read_data == 8'h7E)
            $display("TEST 5 PASSED: Output held while disabled");
        else
            $display("TEST 5 FAILED: Got %h", read_data);

        $display("\n===== SRAM TEST COMPLETED =====");

        $finish;

    end

endmodule
