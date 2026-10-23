`timescale 1ns/1ps

module register_file_tb;

logic clk;
logic rst;
logic write_enable;

logic [4:0]  read_addr1;
logic [4:0]  read_addr2;
logic [4:0]  write_addr;

logic [31:0] write_data;
logic [31:0] read_data1;
logic [31:0] read_data2;

register_file dut (
    .clk(clk),
    .rst(rst),
    .write_enable(write_enable),
    .read_addr1(read_addr1),
    .read_addr2(read_addr2),
    .write_addr(write_addr),
    .write_data(write_data),
    .read_data1(read_data1),
    .read_data2(read_data2)
);

// Generate a clock with a 10 ns period
initial clk = 0;
always #5 clk = ~clk;

initial begin
    rst = 1;
    write_enable = 0;
    read_addr1 = 0;
    read_addr2 = 0;
    write_addr = 0;
    write_data = 0;

    // Apply reset
    @(posedge clk);
    #1;
    rst = 0;

    // Write 10 to x1
    @(negedge clk);
    write_enable = 1;
    write_addr = 1;
    write_data = 10;

    @(posedge clk);
    #1;

    // Write 20 to x2
    @(negedge clk);
    write_addr = 2;
    write_data = 20;

    @(posedge clk);
    #1;

    // Read x1 and x2
    write_enable = 0;
    read_addr1 = 1;
    read_addr2 = 2;
    #1;

    $display("x1 = %0d, x2 = %0d",
             read_data1, read_data2);

    if (read_data1 !== 32'd10 ||
        read_data2 !== 32'd20)
        $fatal(1, "Register read test failed");

    // Attempt to write 100 to x0
    @(negedge clk);
    write_enable = 1;
    write_addr = 0;
    write_data = 100;

    @(posedge clk);
    #1;

    // x0 must still read as zero
    write_enable = 0;
    read_addr1 = 0;
    #1;

    $display("x0 = %0d", read_data1);

    if (read_data1 !== 32'd0)
        $fatal(1, "x0 test failed");

    $display("REGISTER FILE TESTS PASSED");
    $finish;
end

endmodule
