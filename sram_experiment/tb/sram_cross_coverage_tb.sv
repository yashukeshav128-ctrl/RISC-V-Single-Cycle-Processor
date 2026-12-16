`timescale 1ns/1ps

module sram_cross_coverage_tb;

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

    logic [7:0] reference_mem [0:1023];

    integer i;
    integer errors;
    integer total_transactions;
    integer read_checks;

    // Operation-width cross coverage
    integer write_byte;
    integer write_half;
    integer write_word;

    integer read_byte;
    integer read_half;
    integer read_word;

    // Operation-alignment cross coverage
    integer write_half_aligned;
    integer write_half_unaligned;
    integer write_word_aligned;
    integer write_word_unaligned;

    integer read_half_aligned;
    integer read_half_unaligned;
    integer read_word_aligned;
    integer read_word_unaligned;

    integer randomized_transactions;

    // ------------------------------------------------
    // SRAM MODEL
    // ------------------------------------------------

    sram_1kb u_sram (
        .clk(clk),
        .enable(sram_enable),
        .write_enable(sram_write_enable),
        .address(sram_address),
        .write_data(sram_write_data),
        .read_data(sram_read_data)
    );

    // ------------------------------------------------
    // SRAM CONTROLLER
    // ------------------------------------------------

    sram_data_memory_controller u_controller (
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

    // ------------------------------------------------
    // CLOCK
    // ------------------------------------------------

    initial clk = 0;
    always #5 clk = ~clk;

    // ------------------------------------------------
    // REFERENCE MEMORY UPDATE
    // ------------------------------------------------

    task update_reference;

        input [31:0] addr;
        input integer size;
        input [31:0] data;

        begin

            reference_mem[addr] = data[7:0];

            if (size >= 2)
                reference_mem[addr+1] = data[15:8];

            if (size == 4) begin
                reference_mem[addr+2] = data[23:16];
                reference_mem[addr+3] = data[31:24];
            end

        end

    endtask

    // ------------------------------------------------
    // EXPECTED LOAD VALUE
    // ------------------------------------------------

    function [31:0] expected_load;

        input [31:0] addr;
        input [2:0] f3;

        reg [31:0] temp;

        begin

            temp = 0;

            case (f3)

                3'b000:
                    temp = {{24{reference_mem[addr][7]}},
                            reference_mem[addr]};

                3'b100:
                    temp = {24'b0, reference_mem[addr]};

                3'b001:
                    temp = {{16{reference_mem[addr+1][7]}},
                            reference_mem[addr+1],
                            reference_mem[addr]};

                3'b101:
                    temp = {16'b0,
                            reference_mem[addr+1],
                            reference_mem[addr]};

                3'b010:
                    temp = {
                        reference_mem[addr+3],
                        reference_mem[addr+2],
                        reference_mem[addr+1],
                        reference_mem[addr]
                    };

                default:
                    temp = 0;

            endcase

            expected_load = temp;

        end

    endfunction

    // ------------------------------------------------
    // STORE TRANSACTION
    // ------------------------------------------------

    task perform_store;

        input [31:0] addr;
        input [2:0] f3;
        input [31:0] data;

        integer size;

        begin

            case (f3)
                3'b000: size = 1;
                3'b001: size = 2;
                3'b010: size = 4;
                default: size = 0;
            endcase

            if (size != 0) begin

                @(negedge clk);

                request = 1;
                mem_write = 1;
                funct3 = f3;
                address = addr;
                write_data = data;

                while (ready !== 1'b1)
                    @(posedge clk);

                @(negedge clk);

                request = 0;

                while (ready !== 1'b0)
                    @(posedge clk);

                update_reference(addr, size, data);

                total_transactions = total_transactions + 1;

                // Operation-width coverage

                case (size)

                    1: write_byte = write_byte + 1;
                    2: write_half = write_half + 1;
                    4: write_word = write_word + 1;

                endcase

                // Alignment coverage

                if (size == 2) begin

                    if ((addr % 2) == 0)
                        write_half_aligned =
                            write_half_aligned + 1;
                    else
                        write_half_unaligned =
                            write_half_unaligned + 1;

                end

                if (size == 4) begin

                    if ((addr % 4) == 0)
                        write_word_aligned =
                            write_word_aligned + 1;
                    else
                        write_word_unaligned =
                            write_word_unaligned + 1;

                end

            end

        end

    endtask

    // ------------------------------------------------
    // LOAD TRANSACTION
    // ------------------------------------------------

    task perform_load;

        input [31:0] addr;
        input [2:0] f3;

        integer size;
        reg [31:0] expected;

        begin

            case (f3)

                3'b000, 3'b100: size = 1;
                3'b001, 3'b101: size = 2;
                3'b010:         size = 4;
                default:        size = 0;

            endcase

            if (size != 0) begin

                expected = expected_load(addr, f3);

                @(negedge clk);

                request = 1;
                mem_write = 0;
                funct3 = f3;
                address = addr;
                write_data = 0;

                while (ready !== 1'b1)
                    @(posedge clk);

                // Check returned data

                if (read_data !== expected) begin

                    $display(
                        "FAIL: Address=%0d F3=%b Expected=%h Got=%h",
                        addr, f3, expected, read_data
                    );

                    errors = errors + 1;

                end
                else begin

                    $display(
                        "PASS: Address=%0d F3=%b Data=%h",
                        addr, f3, read_data
                    );

                end

                read_checks = read_checks + 1;

                @(negedge clk);

                request = 0;

                while (ready !== 1'b0)
                    @(posedge clk);

                total_transactions = total_transactions + 1;

                // Operation-width coverage

                case (size)

                    1: read_byte = read_byte + 1;
                    2: read_half = read_half + 1;
                    4: read_word = read_word + 1;

                endcase

                // Alignment coverage

                if (size == 2) begin

                    if ((addr % 2) == 0)
                        read_half_aligned =
                            read_half_aligned + 1;
                    else
                        read_half_unaligned =
                            read_half_unaligned + 1;

                end

                if (size == 4) begin

                    if ((addr % 4) == 0)
                        read_word_aligned =
                            read_word_aligned + 1;
                    else
                        read_word_unaligned =
                            read_word_unaligned + 1;

                end

            end

        end

    endtask

    // ------------------------------------------------
    // TEST INITIALIZATION
    // ------------------------------------------------

    initial begin

        reset = 1;

        request = 0;
        mem_write = 0;
        funct3 = 0;
        address = 0;
        write_data = 0;

        errors = 0;
        total_transactions = 0;
        read_checks = 0;

        write_byte = 0;
        write_half = 0;
        write_word = 0;

        read_byte = 0;
        read_half = 0;
        read_word = 0;

        write_half_aligned = 0;
        write_half_unaligned = 0;
        write_word_aligned = 0;
        write_word_unaligned = 0;

        read_half_aligned = 0;
        read_half_unaligned = 0;
        read_word_aligned = 0;
        read_word_unaligned = 0;

        randomized_transactions = 0;

        for (i = 0; i < 1024; i = i + 1)
            reference_mem[i] = 0;

        repeat (3) @(posedge clk);

        @(negedge clk);
        reset = 0;

        // --------------------------------------------
        // DIRECTED CROSS-COVERAGE TESTS
        // --------------------------------------------

        $display("\n==================================");
        $display("DIRECTED CROSS-COVERAGE TESTS");
        $display("==================================");

        // BYTE

        perform_store(20, 3'b000, 32'h000000A5);
        perform_load (20, 3'b000);
        perform_load (20, 3'b100);

        // HALFWORD ALIGNED

        perform_store(40, 3'b001, 32'h0000ABCD);
        perform_load (40, 3'b001);
        perform_load (40, 3'b101);

        // HALFWORD UNALIGNED

        perform_store(51, 3'b001, 32'h00001234);
        perform_load (51, 3'b001);
        perform_load (51, 3'b101);

        // WORD ALIGNED

        perform_store(100, 3'b010, 32'h12345678);
        perform_load (100, 3'b010);

        // WORD UNALIGNED

        perform_store(111, 3'b010, 32'h89ABCDEF);
        perform_load (111, 3'b010);

        // --------------------------------------------
        // RANDOMIZED CROSS-COVERAGE TESTS
        // --------------------------------------------

        $display("\n==================================");
        $display("RANDOMIZED CROSS-COVERAGE TESTS");
        $display("==================================");

        for (i = 0; i < 50; i = i + 1) begin

            case ($urandom_range(0,2))

                0: begin
                    // Byte
                    perform_store(
                        $urandom_range(200,900),
                        3'b000,
                        $urandom
                    );

                    perform_load(
                        address,
                        3'b100
                    );
                end

                1: begin
                    // Halfword
                    perform_store(
                        $urandom_range(200,900),
                        3'b001,
                        $urandom
                    );

                    perform_load(
                        address,
                        3'b101
                    );
                end

                2: begin
                    // Word
                    perform_store(
                        $urandom_range(200,900),
                        3'b010,
                        $urandom
                    );

                    perform_load(
                        address,
                        3'b010
                    );
                end

            endcase

            randomized_transactions =
                randomized_transactions + 1;

        end

        // --------------------------------------------
        // COVERAGE REPORT
        // --------------------------------------------

        $display("\n");
        $display("==========================================");
        $display("       SRAM CROSS COVERAGE REPORT");
        $display("==========================================");

        $display("\nOPERATION x WIDTH");

        $display("Write + Byte      : %0d", write_byte);
        $display("Write + Halfword  : %0d", write_half);
        $display("Write + Word      : %0d", write_word);

        $display("Read + Byte       : %0d", read_byte);
        $display("Read + Halfword   : %0d", read_half);
        $display("Read + Word       : %0d", read_word);

        $display("\nOPERATION x ALIGNMENT");

        $display("Write + Half aligned     : %0d",
                 write_half_aligned);

        $display("Write + Half unaligned   : %0d",
                 write_half_unaligned);

        $display("Write + Word aligned     : %0d",
                 write_word_aligned);

        $display("Write + Word unaligned   : %0d",
                 write_word_unaligned);

        $display("Read + Half aligned      : %0d",
                 read_half_aligned);

        $display("Read + Half unaligned    : %0d",
                 read_half_unaligned);

        $display("Read + Word aligned      : %0d",
                 read_word_aligned);

        $display("Read + Word unaligned    : %0d",
                 read_word_unaligned);

        $display("\nTRANSACTION SUMMARY");

        $display("Total transactions      : %0d",
                 total_transactions);

        $display("Read checks              : %0d",
                 read_checks);

        $display("Randomized iterations    : %0d",
                 randomized_transactions);

        $display("Failed checks            : %0d",
                 errors);

        $display("==========================================");

        if (
            errors == 0 &&
            write_byte > 0 &&
            write_half > 0 &&
            write_word > 0 &&
            read_byte > 0 &&
            read_half > 0 &&
            read_word > 0 &&
            write_half_aligned > 0 &&
            write_half_unaligned > 0 &&
            write_word_aligned > 0 &&
            write_word_unaligned > 0 &&
            read_half_aligned > 0 &&
            read_half_unaligned > 0 &&
            read_word_aligned > 0 &&
            read_word_unaligned > 0
        ) begin

            $display("\nALL DEFINED CROSS-COVERAGE BINS HIT!");
            $display("ALL CROSS-COVERAGE TESTS PASSED!");

        end
        else begin

            $display("\nCROSS-COVERAGE TARGETS NOT FULLY HIT!");

        end

        $finish;

    end

endmodule
