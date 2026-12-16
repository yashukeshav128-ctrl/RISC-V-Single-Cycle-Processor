`timescale 1ns/1ps

module sram_coverage_tb;

    logic clk, reset;
    logic request, mem_write;
    logic [2:0] funct3;
    logic [31:0] address, write_data;
    logic ready;
    logic [31:0] read_data;

    logic sram_enable, sram_write_enable;
    logic [9:0] sram_address;
    logic [7:0] sram_write_data, sram_read_data;

    logic [7:0] reference_mem [0:1023];

    integer passed, failed;
    integer transactions, read_checks;

    integer i, offset, width;
    integer seed;

    logic [31:0] random_data;
    logic [31:0] expected_data;
    logic [31:0] actual_data;

    // ----------------------------------
    // FUNCTIONAL COVERAGE COUNTERS
    // ----------------------------------

    integer read_count, write_count;

    integer byte_count;
    integer halfword_count;
    integer word_count;

    integer signed_load_count;
    integer unsigned_load_count;

    integer aligned_count;
    integer unaligned_count;

    integer low_address_count;
    integer middle_address_count;
    integer high_address_count;

    integer randomized_count;
    integer random_phase;

    integer operation_bins;
    integer width_bins;
    integer load_bins;
    integer alignment_bins;
    integer address_bins;

    // ----------------------------------
    // SRAM MODEL
    // ----------------------------------

    sram_1kb dut_sram (
        .clk(clk),
        .enable(sram_enable),
        .write_enable(sram_write_enable),
        .address(sram_address),
        .write_data(sram_write_data),
        .read_data(sram_read_data)
    );

    // ----------------------------------
    // SRAM CONTROLLER
    // ----------------------------------

    sram_data_memory_controller dut_controller (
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
    // CLOCK
    // ----------------------------------

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // ----------------------------------
    // CHECK TASK
    // ----------------------------------

    task automatic check(
        input logic condition,
        input string message
    );
    begin
        if (condition) begin
            passed = passed + 1;
            $display("PASS: %s", message);
        end
        else begin
            failed = failed + 1;
            $display("FAIL: %s", message);
        end
    end
    endtask

    // ----------------------------------
    // REFERENCE MEMORY LOAD
    // ----------------------------------

    function automatic [31:0] reference_load(
        input integer addr,
        input logic [2:0] f3
    );

        logic [31:0] value;

        begin
            value = 0;

            case (f3)

                3'b000, 3'b100:
                    value = reference_mem[addr];

                3'b001, 3'b101:
                    value = {
                        reference_mem[addr+1],
                        reference_mem[addr]
                    };

                3'b010:
                    value = {
                        reference_mem[addr+3],
                        reference_mem[addr+2],
                        reference_mem[addr+1],
                        reference_mem[addr]
                    };

                default:
                    value = 0;

            endcase

            case (f3)

                3'b000:
                    reference_load =
                        {{24{value[7]}}, value[7:0]};

                3'b001:
                    reference_load =
                        {{16{value[15]}}, value[15:0]};

                3'b010:
                    reference_load = value;

                3'b100:
                    reference_load = {24'b0, value[7:0]};

                3'b101:
                    reference_load = {16'b0, value[15:0]};

                default:
                    reference_load = 0;

            endcase
        end

    endfunction

    // ----------------------------------
    // TRANSACTION TASK
    // ----------------------------------

    task automatic transact(
        input logic wr,
        input logic [2:0] f3,
        input logic [31:0] addr,
        input logic [31:0] data,
        output logic [31:0] result
    );

        integer wait_count;

        begin

            @(negedge clk);

            request = 1;
            mem_write = wr;
            funct3 = f3;
            address = addr;
            write_data = data;

            wait_count = 0;

            while (ready !== 1'b1 && wait_count < 40) begin
                @(negedge clk);
                wait_count = wait_count + 1;
            end

            if (ready !== 1'b1) begin

                failed = failed + 1;

                $display(
                    "FAIL: Transaction timeout at address %0d",
                    addr
                );

                result = 0;

            end
            else begin

                result = read_data;
                transactions = transactions + 1;

                // --------------------------
                // READ / WRITE COVERAGE
                // --------------------------

                if (wr)
                    write_count = write_count + 1;
                else
                    read_count = read_count + 1;

                // --------------------------
                // ACCESS WIDTH COVERAGE
                // --------------------------

                case (f3)

                    3'b000, 3'b100:
                        byte_count = byte_count + 1;

                    3'b001, 3'b101:
                        halfword_count = halfword_count + 1;

                    3'b010:
                        word_count = word_count + 1;

                endcase

                // --------------------------
                // LOAD TYPE COVERAGE
                // --------------------------

                if (!wr) begin

                    case (f3)

                        3'b000, 3'b001:
                            signed_load_count =
                                signed_load_count + 1;

                        3'b100, 3'b101:
                            unsigned_load_count =
                                unsigned_load_count + 1;

                    endcase

                end

                // --------------------------
                // ALIGNMENT COVERAGE
                // --------------------------

                case (f3)

                    3'b001, 3'b101: begin

                        if (addr % 2 == 0)
                            aligned_count = aligned_count + 1;
                        else
                            unaligned_count = unaligned_count + 1;

                    end

                    3'b010: begin

                        if (addr % 4 == 0)
                            aligned_count = aligned_count + 1;
                        else
                            unaligned_count = unaligned_count + 1;

                    end

                endcase

                // --------------------------
                // ADDRESS COVERAGE
                // --------------------------

                if (addr < 16)
                    low_address_count =
                        low_address_count + 1;

                else if (addr < 512)
                    middle_address_count =
                        middle_address_count + 1;

                else
                    high_address_count =
                        high_address_count + 1;

                // --------------------------
                // RANDOMIZED COVERAGE
                // --------------------------

                if (random_phase)
                    randomized_count =
                        randomized_count + 1;

            end

            // Release request

            @(negedge clk);
            request = 0;

            wait_count = 0;

            while (ready !== 1'b0 && wait_count < 10) begin
                @(negedge clk);
                wait_count = wait_count + 1;
            end

            if (ready !== 1'b0) begin

                failed = failed + 1;

                $display("FAIL: Response did not release");

            end

        end

    endtask

    // ----------------------------------
    // STORE TASK
    // ----------------------------------

    task automatic coverage_store(
        input logic [2:0] f3,
        input integer addr,
        input logic [31:0] data
    );

        integer count;
        integer k;

        logic [31:0] unused_result;

        begin

            case (f3)

                3'b000: count = 1;
                3'b001: count = 2;
                3'b010: count = 4;

                default: count = 0;

            endcase

            transact(
                1'b1,
                f3,
                addr,
                data,
                unused_result
            );

            if (count > 0 && addr >= 0 && addr + count <= 1024) begin

                for (k = 0; k < count; k = k + 1)
                    reference_mem[addr+k] = data >> (8*k);

            end

            $display(
                "STORE: address=%0d width=%0d data=%08h",
                addr, count, data
            );

        end

    endtask

    // ----------------------------------
    // LOAD AND SCOREBOARD TASK
    // ----------------------------------

    task automatic coverage_load(
        input logic [2:0] f3,
        input integer addr
    );

        begin

            expected_data = reference_load(addr, f3);

            transact(
                1'b0,
                f3,
                addr,
                0,
                actual_data
            );

            read_checks = read_checks + 1;

            check(
                actual_data === expected_data,
                $sformatf(
                    "Address=%0d funct3=%b expected=%08h actual=%08h",
                    addr,
                    f3,
                    expected_data,
                    actual_data
                )
            );

        end

    endtask

    // ----------------------------------
    // MAIN TEST
    // ----------------------------------

    initial begin

        reset = 1;
        request = 0;
        mem_write = 0;
        funct3 = 0;
        address = 0;
        write_data = 0;

        passed = 0;
        failed = 0;

        transactions = 0;
        read_checks = 0;

        read_count = 0;
        write_count = 0;

        byte_count = 0;
        halfword_count = 0;
        word_count = 0;

        signed_load_count = 0;
        unsigned_load_count = 0;

        aligned_count = 0;
        unaligned_count = 0;

        low_address_count = 0;
        middle_address_count = 0;
        high_address_count = 0;

        randomized_count = 0;
        random_phase = 0;

        seed = 32'h12345678;

        $display("\n======================================");
        $display(" SRAM FUNCTIONAL COVERAGE TESTBENCH");
        $display("======================================");

        // Initialize reference and SRAM memories

        for (i = 0; i < 1024; i = i + 1) begin

            reference_mem[i] = 0;
            dut_sram.memory[i] = 0;

        end

        repeat (3) @(posedge clk);

        @(negedge clk);
        reset = 0;

        // ==================================
        // DIRECTED TESTS
        // ==================================

        $display("\nDIRECTED TESTS");

        // Byte accesses

        coverage_store(3'b000, 0, 32'h000000AB);
        coverage_load(3'b100, 0);
        coverage_load(3'b000, 0);

        coverage_store(3'b000, 1023, 32'h000000CD);
        coverage_load(3'b100, 1023);
        coverage_load(3'b000, 1023);

        // Halfword accesses: aligned and unaligned

        coverage_store(3'b001, 104, 32'h0000CDEF);
        coverage_load(3'b101, 104);
        coverage_load(3'b001, 104);

        coverage_store(3'b001, 105, 32'h0000ABCD);
        coverage_load(3'b101, 105);
        coverage_load(3'b001, 105);

        // Word accesses: aligned and unaligned

        coverage_store(3'b010, 112, 32'h89ABCDEF);
        coverage_load(3'b010, 112);

        coverage_store(3'b010, 111, 32'h76543210);
        coverage_load(3'b010, 111);

        // Middle and high address regions

        coverage_store(3'b000, 512, 32'h000000EF);
        coverage_load(3'b100, 512);

        coverage_store(3'b010, 1020, 32'hAABBCCDD);
        coverage_load(3'b010, 1020);

        // ==================================
        // RANDOMIZED TESTS
        // ==================================

        $display("\nRANDOMIZED TESTS");

        random_phase = 1;

        for (i = 0; i < 50; i = i + 1) begin

            offset = $urandom_range(0, 800);
            width = $urandom_range(0, 2);
            random_data = $urandom(seed);

            case (width)

                // BYTE

                0: begin

                    coverage_store(
                        3'b000,
                        offset,
                        random_data
                    );

                    coverage_load(3'b100, offset);
                    coverage_load(3'b000, offset);

                end

                // HALFWORD

                1: begin

                    coverage_store(
                        3'b001,
                        offset,
                        random_data
                    );

                    coverage_load(3'b101, offset);
                    coverage_load(3'b001, offset);

                end

                // WORD

                2: begin

                    coverage_store(
                        3'b010,
                        offset,
                        random_data
                    );

                    coverage_load(3'b010, offset);

                end

            endcase

        end

        random_phase = 0;

        // ==================================
        // COVERAGE BIN CALCULATION
        // ==================================

        operation_bins = 0;

        if (read_count > 0)
            operation_bins = operation_bins + 1;

        if (write_count > 0)
            operation_bins = operation_bins + 1;


        width_bins = 0;

        if (byte_count > 0)
            width_bins = width_bins + 1;

        if (halfword_count > 0)
            width_bins = width_bins + 1;

        if (word_count > 0)
            width_bins = width_bins + 1;


        load_bins = 0;

        if (signed_load_count > 0)
            load_bins = load_bins + 1;

        if (unsigned_load_count > 0)
            load_bins = load_bins + 1;


        alignment_bins = 0;

        if (aligned_count > 0)
            alignment_bins = alignment_bins + 1;

        if (unaligned_count > 0)
            alignment_bins = alignment_bins + 1;


        address_bins = 0;

        if (low_address_count > 0)
            address_bins = address_bins + 1;

        if (middle_address_count > 0)
            address_bins = address_bins + 1;

        if (high_address_count > 0)
            address_bins = address_bins + 1;


        // ==================================
        // FINAL COVERAGE REPORT
        // ==================================

        $display("\n");
        $display("======================================");
        $display(" SRAM FUNCTIONAL COVERAGE REPORT");
        $display("======================================");

        $display("\nOPERATION COVERAGE");

        $display("Read transactions  : %0d", read_count);
        $display("Write transactions : %0d", write_count);

        $display(
            "Operation bins     : %0d/2 (%0d%%)",
            operation_bins,
            operation_bins * 100 / 2
        );


        $display("\nACCESS WIDTH COVERAGE");

        $display("Byte accesses      : %0d", byte_count);
        $display("Halfword accesses  : %0d", halfword_count);
        $display("Word accesses      : %0d", word_count);

        $display(
            "Width bins         : %0d/3 (%0d%%)",
            width_bins,
            width_bins * 100 / 3
        );


        $display("\nLOAD TYPE COVERAGE");

        $display("Signed loads       : %0d", signed_load_count);
        $display("Unsigned loads     : %0d", unsigned_load_count);

        $display(
            "Load type bins     : %0d/2 (%0d%%)",
            load_bins,
            load_bins * 100 / 2
        );


        $display("\nALIGNMENT COVERAGE");

        $display("Aligned accesses   : %0d", aligned_count);
        $display("Unaligned accesses : %0d", unaligned_count);

        $display(
            "Alignment bins     : %0d/2 (%0d%%)",
            alignment_bins,
            alignment_bins * 100 / 2
        );


        $display("\nADDRESS COVERAGE");

        $display("Low addresses      : %0d", low_address_count);
        $display("Middle addresses   : %0d", middle_address_count);
        $display("High addresses     : %0d", high_address_count);

        $display(
            "Address bins       : %0d/3 (%0d%%)",
            address_bins,
            address_bins * 100 / 3
        );


        $display("\nRANDOMIZED COVERAGE");

        $display(
            "Random transactions: %0d",
            randomized_count
        );


        $display("\nSCOREBOARD RESULTS");

        $display("Total transactions : %0d", transactions);
        $display("Read checks        : %0d", read_checks);
        $display("Passed checks      : %0d", passed);
        $display("Failed checks      : %0d", failed);


        $display("\n======================================");

        if (failed == 0 &&
            operation_bins == 2 &&
            width_bins == 3 &&
            load_bins == 2 &&
            alignment_bins == 2 &&
            address_bins == 3 &&
            randomized_count > 0)

            $display("ALL FUNCTIONAL COVERAGE TARGETS HIT!");

        else

            $display("SOME FUNCTIONAL COVERAGE TARGETS MISSED!");

        $display("======================================");

        $finish;

    end

endmodule
