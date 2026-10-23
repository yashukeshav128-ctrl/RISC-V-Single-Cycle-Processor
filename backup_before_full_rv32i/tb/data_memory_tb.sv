module data_memory_tb;

    logic clk;
    logic mem_read;
    logic mem_write;
    logic [31:0] address;
    logic [31:0] write_data;
    logic [31:0] read_data;

    data_memory dut (
        .clk(clk),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .address(address),
        .write_data(write_data),
        .read_data(read_data)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    initial begin
        $display("Starting Data Memory Tests");

        // Initialize control signals
        mem_read = 1'b0;
        mem_write = 1'b0;
        address = 32'd16;
        write_data = 32'd100;

        // Store 100 at address 16
        @(negedge clk);
        mem_write = 1'b1;

        @(posedge clk);
        #1;
        mem_write = 1'b0;

        $display("Stored value 100 at address 16");

        // Read the stored value
        mem_read = 1'b1;
        #1;

        $display("Read data = %0d", read_data);

        if (read_data !== 32'd100)
            $fatal(1, "DATA MEMORY READ TEST FAILED");

        // Write a second value at address 20
        @(negedge clk);
        address = 32'd20;
        write_data = 32'd250;
        mem_write = 1'b1;
        mem_read = 1'b0;

        @(posedge clk);
        #1;
        mem_write = 1'b0;

        // Read the second value
        mem_read = 1'b1;
        #1;

        $display("Read data at address 20 = %0d", read_data);

        if (read_data !== 32'd250)
            $fatal(1, "SECOND MEMORY TEST FAILED");

        $display("DATA MEMORY TESTS PASSED");

        $finish;
    end

endmodule
