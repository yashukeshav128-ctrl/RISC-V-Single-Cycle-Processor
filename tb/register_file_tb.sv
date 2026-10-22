`timescale 1ns/1ps

module register_file_tb;

    logic clk;
    logic reset;
    logic reg_write;

    logic [4:0] rs1, rs2, rd;
    logic [31:0] write_data;
    logic [31:0] read_data1, read_data2;

    integer passed = 0;
    integer failed = 0;

    register_file dut (
        .clk(clk),
        .reset(reset),
        .rs1(rs1),
        .rs2(rs2),
        .rd(rd),
        .write_data(write_data),
        .reg_write(reg_write),
        .read_data1(read_data1),
        .read_data2(read_data2)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    task automatic check_read(
        input logic [4:0] address,
        input logic [31:0] expected,
        input string test_name
    );
        begin
            rs1 = address;
            #1;
            if (read_data1 === expected) begin
                $display("PASS: %s", test_name);
                passed = passed + 1;
            end else begin
                $display("FAIL: %s | expected=%h actual=%h",
                         test_name, expected, read_data1);
                failed = failed + 1;
            end
        end
    endtask

    initial begin
        reset = 1;
        reg_write = 0;
        rs1 = 0;
        rs2 = 0;
        rd = 0;
        write_data = 0;

        // Reset all registers.
        repeat (2) @(posedge clk);
        @(negedge clk);
        reset = 0;

        // Write 10 to x1.
        @(negedge clk);
        reg_write = 1;
        rd = 1;
        write_data = 10;
        @(posedge clk);
        #1;

        // Write 20 to x2.
        @(negedge clk);
        rd = 2;
        write_data = 20;
        @(posedge clk);
        #1;

        @(negedge clk);
        reg_write = 0;

        check_read(1, 32'd10, "Read x1 = 10");
        check_read(2, 32'd20, "Read x2 = 20");
        check_read(0, 32'd0, "x0 always reads zero");

        // Attempt to write 100 to x0.
        @(negedge clk);
        reg_write = 1;
        rd = 0;
        write_data = 100;
        @(posedge clk);
        #1;

        @(negedge clk);
        reg_write = 0;
        check_read(0, 32'd0, "Writing x0 does not change x0");

        // Reset should clear the stored registers.
        @(negedge clk);
        reset = 1;
        @(posedge clk);
        #1;

        @(negedge clk);
        reset = 0;
        check_read(1, 32'd0, "Reset clears x1");
        check_read(2, 32'd0, "Reset clears x2");

        $display("--------------------------------");
        $display("REGISTER FILE SUMMARY: %0d passed, %0d failed",
                 passed, failed);

        if (failed == 0)
            $display("ALL REGISTER FILE TESTS PASSED");
        else
            $display("REGISTER FILE TESTS FAILED");

        $finish;
    end

endmodule
