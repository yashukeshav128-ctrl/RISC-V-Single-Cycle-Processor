`timescale 1ns/1ps

module sram_data_memory_controller_tb;

    logic clk;
    logic reset;

    // CPU interface
    logic request;
    logic mem_write;
    logic [2:0] funct3;
    logic [31:0] address;
    logic [31:0] write_data;

    logic ready;
    logic [31:0] read_data;

    // SRAM interface
    logic sram_enable;
    logic sram_write_enable;
    logic [9:0] sram_address;
    logic [7:0] sram_write_data;
    logic [7:0] sram_read_data;

    integer pass_count;
    integer fail_count;

    // -----------------------------------------
    // Controller instantiation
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
        .read_data(read_data),
        .sram_enable(sram_enable),
        .sram_write_enable(sram_write_enable),
        .sram_address(sram_address),
        .sram_write_data(sram_write_data),
        .sram_read_data(sram_read_data)
    );

    // -----------------------------------------
    // SRAM instantiation
    // -----------------------------------------

    sram_1kb memory (
        .clk(clk),
        .enable(sram_enable),
        .write_enable(sram_write_enable),
        .address(sram_address),
        .write_data(sram_write_data),
        .read_data(sram_read_data)
    );

    // -----------------------------------------
    // Clock generation
    // -----------------------------------------

    always #5 clk = ~clk;

    // -----------------------------------------
    // Request task
    // -----------------------------------------

    task automatic memory_request(
        input logic        wr,
        input logic [2:0]  operation,
        input logic [31:0] addr,
        input logic [31:0] data
    );

        integer timeout_count;

        begin

            @(negedge clk);

            request    = 1'b1;
            mem_write  = wr;
            funct3     = operation;
            address    = addr;
            write_data = data;

            timeout_count = 0;

            while (ready !== 1'b1 && timeout_count < 30) begin
                @(negedge clk);
                timeout_count = timeout_count + 1;
            end

            if (ready !== 1'b1) begin
                $display("ERROR: Controller timeout!");
                fail_count = fail_count + 1;
            end

            request = 1'b0;

        end

    endtask

    // -----------------------------------------
    // Result checking task
    // -----------------------------------------

    task automatic check_result(
        input logic [31:0] expected,
        input string test_name
    );

        begin

            if (read_data === expected) begin

                $display(
                    "PASS: %s | Result = %h",
                    test_name, read_data
                );

                pass_count = pass_count + 1;

            end

            else begin

                $display(
                    "FAIL: %s | Expected = %h Got = %h",
                    test_name, expected, read_data
                );

                fail_count = fail_count + 1;

            end

        end

    endtask

    // -----------------------------------------
    // SRAM individual byte checking
    // -----------------------------------------

    task automatic check_sram_byte(
        input logic [9:0] addr,
        input logic [7:0] expected,
        input string test_name
    );

        begin

            if (memory.memory[addr] === expected) begin

                $display(
                    "PASS: %s | Address = %0d | Data = %h",
                    test_name, addr, memory.memory[addr]
                );

                pass_count = pass_count + 1;

            end

            else begin

                $display(
                    "FAIL: %s | Address = %0d | Expected = %h | Got = %h",
                    test_name, addr, expected, memory.memory[addr]
                );

                fail_count = fail_count + 1;

            end

        end

    endtask

    // -----------------------------------------
    // Main test sequence
    // -----------------------------------------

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

        $display("\n====================================");
        $display(" SRAM DATA MEMORY CONTROLLER TEST");
        $display("====================================");

        repeat (2) @(negedge clk);
        reset = 0;

        // -------------------------------------
        // TEST 1: SB + LBU
        // -------------------------------------

        memory_request(1'b1, 3'b000, 32'd10, 32'h000000A5);
        memory_request(1'b0, 3'b100, 32'd10, 32'd0);

        check_result(32'h000000A5, "SB + LBU");

        // -------------------------------------
        // TEST 2: SH + LHU
        // -------------------------------------

        memory_request(1'b1, 3'b001, 32'd20, 32'h000080AB);
        memory_request(1'b0, 3'b101, 32'd20, 32'd0);

        check_result(32'h000080AB, "SH + LHU");

        // -------------------------------------
        // TEST 3: SW + LW
        // -------------------------------------

        memory_request(1'b1, 3'b010, 32'd30, 32'h12345678);

        check_sram_byte(10'd30, 8'h78, "SW Byte 0");
        check_sram_byte(10'd31, 8'h56, "SW Byte 1");
        check_sram_byte(10'd32, 8'h34, "SW Byte 2");
        check_sram_byte(10'd33, 8'h12, "SW Byte 3");

        memory_request(1'b0, 3'b010, 32'd30, 32'd0);

        check_result(32'h12345678, "SW + LW");

        // -------------------------------------
        // TEST 4: LB sign extension
        // -------------------------------------

        memory_request(1'b1, 3'b000, 32'd40, 32'h000000AB);
        memory_request(1'b0, 3'b000, 32'd40, 32'd0);

        check_result(32'hFFFFFFAB, "LB sign extension");

        // -------------------------------------
        // TEST 5: LH sign extension
        // -------------------------------------

        memory_request(1'b1, 3'b001, 32'd50, 32'h000080AB);
        memory_request(1'b0, 3'b001, 32'd50, 32'd0);

        check_result(32'hFFFF80AB, "LH sign extension");

        // -------------------------------------
        // TEST 6: Little-endian verification
        // -------------------------------------

        memory_request(1'b0, 3'b010, 32'd30, 32'd0);

        check_result(32'h12345678, "Little-endian LW");

        // -------------------------------------
        // TEST 7: Last valid byte
        // -------------------------------------

        memory_request(1'b1, 3'b000, 32'd1023, 32'h0000007E);
        memory_request(1'b0, 3'b100, 32'd1023, 32'd0);

        check_result(32'h0000007E, "Last valid byte");

        // -------------------------------------
        // TEST 8: Invalid boundary read
        // -------------------------------------

        memory_request(1'b0, 3'b010, 32'd1023, 32'd0);

        check_result(32'h00000000, "Invalid LW boundary");

        // -------------------------------------
        // TEST 9: Invalid write protection
        // -------------------------------------

        memory_request(
            1'b1, 3'b010, 32'd1023, 32'hDEADBEEF
        );

        check_sram_byte(
            10'd1023, 8'h7E,
            "Invalid SW must not modify SRAM"
        );

        // -------------------------------------
        // TEST 10: Invalid load operation
        // -------------------------------------

        memory_request(1'b0, 3'b011, 32'd10, 32'd0);

        check_result(32'h00000000, "Invalid load operation");

        // -------------------------------------
        // TEST 11: Consecutive memory requests
        // -------------------------------------

        memory_request(1'b1, 3'b000, 32'd100, 32'h000000AA);
        memory_request(1'b1, 3'b000, 32'd101, 32'h000000BB);
        memory_request(1'b0, 3'b100, 32'd100, 32'd0);

        check_result(
            32'h000000AA,
            "Consecutive request - Address 100"
        );

        memory_request(1'b0, 3'b100, 32'd101, 32'd0);

        check_result(
            32'h000000BB,
            "Consecutive request - Address 101"
        );

        // -------------------------------------
        // TEST 12: Partial-write preservation
        // -------------------------------------

        memory_request(1'b1, 3'b010, 32'd200, 32'h11223344);

        memory_request(1'b1, 3'b000, 32'd201, 32'h000000AA);

        memory_request(1'b0, 3'b010, 32'd200, 32'd0);

        check_result(
            32'h1122AA44,
            "SB preserves neighbouring bytes"
        );

        memory_request(1'b1, 3'b001, 32'd202, 32'h0000BBCC);

        memory_request(1'b0, 3'b010, 32'd200, 32'd0);

        check_result(
            32'hBBCCAA44,
            "SH preserves neighbouring bytes"
        );

        memory_request(1'b1, 3'b010, 32'd200, 32'hDEADBEEF);

        memory_request(1'b0, 3'b010, 32'd200, 32'd0);

        check_result(
            32'hDEADBEEF,
            "SW updates all four bytes"
        );

        // -------------------------------------
        // TEST 13: Reset behaviour
        // -------------------------------------

        memory_request(1'b1, 3'b010, 32'd300, 32'hCAFEBABE);

        // TEST 13A: Reset while IDLE

        @(negedge clk);
        reset = 1'b1;

        @(posedge clk);
        #1;

        @(negedge clk);
        reset = 1'b0;

        memory_request(1'b0, 3'b010, 32'd300, 32'd0);

        check_result(
            32'hCAFEBABE,
            "Reset while IDLE preserves SRAM data"
        );

        // TEST 13B: Reset during READ

        @(negedge clk);

        request    = 1'b1;
        mem_write  = 1'b0;
        funct3     = 3'b010;
        address    = 32'd300;
        write_data = 32'd0;

        @(posedge clk);
        #1;

        @(negedge clk);

        reset   = 1'b1;
        request = 1'b0;

        @(posedge clk);
        #1;

        if (ready === 1'b0) begin
            $display("PASS: Reset during READ returns controller to IDLE");
            pass_count = pass_count + 1;
        end
        else begin
            $display("FAIL: Controller did not return to IDLE after reset");
            fail_count = fail_count + 1;
        end

        @(negedge clk);
        reset = 1'b0;

        // TEST 13C: Verify SRAM data after reset

        memory_request(1'b0, 3'b010, 32'd300, 32'd0);

        check_result(
            32'hCAFEBABE,
            "Active reset preserves SRAM contents"
        );

        // -------------------------------------
        // TEST 14: Address verification
        // -------------------------------------

        memory_request(1'b1, 3'b000, 32'd0, 32'h000000AB);
        memory_request(1'b0, 3'b100, 32'd0, 32'd0);

        check_result(32'h000000AB, "Address zero access");

        memory_request(1'b1, 3'b010, 32'd1, 32'h12345678);
        memory_request(1'b0, 3'b010, 32'd1, 32'd0);

        check_result(
            32'h12345678,
            "Unaligned word access at address 1"
        );

        memory_request(1'b1, 3'b010, 32'd512, 32'hAABBCCDD);
        memory_request(1'b0, 3'b010, 32'd512, 32'd0);

        check_result(32'hAABBCCDD, "Middle memory access");

        memory_request(1'b1, 3'b010, 32'd1020, 32'h87654321);
        memory_request(1'b0, 3'b010, 32'd1020, 32'd0);

        check_result(32'h87654321, "Last valid word access");

        memory_request(1'b0, 3'b010, 32'd1024, 32'd0);

        check_result(32'h00000000, "Invalid address 1024 read");

        memory_request(1'b1, 3'b010, 32'd1024, 32'hDEADBEEF);

        check_sram_byte(
            10'd0, 8'hAB,
            "Invalid write must preserve address zero"
        );

        // -------------------------------------
        // TEST 15: High address-bit verification
        // -------------------------------------

        memory_request(1'b0, 3'b010, 32'h00000400, 32'd0);

        check_result(
            32'h00000000,
            "Reject address 0x00000400"
        );

        memory_request(1'b1, 3'b000, 32'h00000400, 32'h00000055);

        check_sram_byte(
            10'd0, 8'hAB,
            "Invalid 0x400 write protection"
        );

        memory_request(1'b0, 3'b010, 32'h00000800, 32'd0);

        check_result(
            32'h00000000,
            "Reject address 0x00000800"
        );

        memory_request(1'b1, 3'b000, 32'h00000800, 32'h00000066);

        check_sram_byte(
            10'd0, 8'hAB,
            "Invalid 0x800 write protection"
        );

        memory_request(1'b0, 3'b010, 32'h80000000, 32'd0);

        check_result(
            32'h00000000,
            "Reject address 0x80000000"
        );

        memory_request(1'b1, 3'b000, 32'h80000000, 32'h00000077);

        check_sram_byte(
            10'd0, 8'hAB,
            "Invalid high-bit write protection"
        );

        // -------------------------------------
        // TEST 16: Reset during multi-byte write
        // -------------------------------------

        memory_request(1'b1, 3'b010, 32'd200, 32'h11223344);

        @(negedge clk);

        request    = 1'b1;
        mem_write  = 1'b1;
        funct3     = 3'b010;
        address    = 32'd200;
        write_data = 32'hAABBCCDD;

        wait (sram_write_enable && sram_address == 10'd201);

        @(negedge clk);
        reset = 1'b1;

        @(posedge clk);
        #1;

        @(posedge clk);
        #1;

        @(negedge clk);
        reset   = 1'b0;
        request = 1'b0;

        check_sram_byte(
            10'd200, 8'hDD,
            "Reset during SW - Byte 0"
        );

        check_sram_byte(
            10'd201, 8'hCC,
            "Reset during SW - Byte 1"
        );

        check_sram_byte(
            10'd202, 8'h22,
            "Reset during SW - Byte 2 preserved"
        );

        check_sram_byte(
            10'd203, 8'h11,
            "Reset during SW - Byte 3 preserved"
        );

        // -------------------------------------
        // TEST 17: Request input latching
        // -------------------------------------

        // Initialize address 500 with known data.

        memory_request(
            1'b1, 3'b000, 32'd500, 32'h0000005A
        );

        // Start an SW operation at address 400.

        @(negedge clk);

        request    = 1'b1;
        mem_write  = 1'b1;
        funct3     = 3'b010;
        address    = 32'd400;
        write_data = 32'hA1B2C3D4;

        // Controller accepts request at next rising edge.

        @(posedge clk);
        #1;

        // Change external inputs after acceptance.
        // Controller should continue using latched values.

        address    = 32'd500;
        write_data = 32'hDEADBEEF;
        funct3     = 3'b000;
        mem_write  = 1'b0;

        // Wait for completion.

        begin : wait_for_latched_request

            integer timeout_count;

            timeout_count = 0;

            while (ready !== 1'b1 && timeout_count < 30) begin
                @(negedge clk);
                timeout_count = timeout_count + 1;
            end

            if (ready !== 1'b1) begin
                $display("FAIL: Request latching timeout");
                fail_count = fail_count + 1;
            end

        end

        // Release request.

        @(negedge clk);
        request = 1'b0;

        // Verify original transaction completed.

        check_sram_byte(
            10'd400, 8'hD4,
            "Request latching - Byte 0"
        );

        check_sram_byte(
            10'd401, 8'hC3,
            "Request latching - Byte 1"
        );

        check_sram_byte(
            10'd402, 8'hB2,
            "Request latching - Byte 2"
        );

        check_sram_byte(
            10'd403, 8'hA1,
            "Request latching - Byte 3"
        );

        // Verify changed external address was not written.

        check_sram_byte(
            10'd500, 8'h5A,
            "Request latching - Original address protection"
        );

        // -------------------------------------
        // FINAL REPORT
        // -------------------------------------

        $display("\n====================================");
        $display(" TEST SUMMARY");
        $display("====================================");

        $display("Passed: %0d", pass_count);
        $display("Failed: %0d", fail_count);

        if (fail_count == 0)
            $display("ALL CONTROLLER TESTS PASSED");
        else
            $display("CONTROLLER TESTS FAILED");

        $display("====================================\n");

        $finish;

    end

endmodule
