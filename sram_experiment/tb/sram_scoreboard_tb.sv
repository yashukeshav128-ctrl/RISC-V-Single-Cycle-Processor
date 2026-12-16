`timescale 1ns/1ps

module sram_scoreboard_tb;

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
    integer timeout;
    integer seed;

    logic [31:0] random_data;
    logic [31:0] expected_data;
    logic [31:0] actual_data;

    sram_1kb dut_sram (
        .clk(clk),
        .enable(sram_enable),
        .write_enable(sram_write_enable),
        .address(sram_address),
        .write_data(sram_write_data),
        .read_data(sram_read_data)
    );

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

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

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
                    value = {reference_mem[addr+1],
                             reference_mem[addr]};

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
                    reference_load = {{24{value[7]}},value[7:0]};

                3'b001:
                    reference_load = {{16{value[15]}},value[15:0]};

                3'b010:
                    reference_load = value;

                3'b100:
                    reference_load = {24'b0,value[7:0]};

                3'b101:
                    reference_load = {16'b0,value[15:0]};

                default:
                    reference_load = 0;
            endcase
        end
    endfunction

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
                $display("FAIL: Transaction timeout at %0d", addr);
                result = 0;
            end
            else begin
                result = read_data;
                transactions = transactions + 1;
            end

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

    task automatic scoreboard_store(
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

            transact(1, f3, addr, data, unused_result);

            for (k = 0; k < count; k = k + 1)
                reference_mem[addr+k] = data >> (8*k);

            $display(
                "STORE: address=%0d width=%0d data=%08h",
                addr, count, data
            );
        end
    endtask

    task automatic scoreboard_load(
        input logic [2:0] f3,
        input integer addr
    );

        begin
            expected_data = reference_load(addr, f3);

            transact(0, f3, addr, 0, actual_data);

            read_checks = read_checks + 1;

            check(
                actual_data === expected_data,
                $sformatf(
                    "Read address=%0d funct3=%b expected=%08h actual=%08h",
                    addr, f3, expected_data, actual_data
                )
            );
        end
    endtask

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

        seed = 32'h12345678;

        $display("\n==================================");
        $display(" SRAM REFERENCE MEMORY SCOREBOARD");
        $display("==================================");

        for (i = 0; i < 1024; i = i + 1) begin
            reference_mem[i] = 0;
            dut_sram.memory[i] = 0;
        end

        repeat (3) @(posedge clk);
        @(negedge clk);
        reset = 0;

        // Directed tests

        $display("\nDIRECTED TESTS:");

        scoreboard_store(3'b000, 100, 32'h000000AB);
        scoreboard_load(3'b100, 100);
        scoreboard_load(3'b000, 100);

        scoreboard_store(3'b001, 105, 32'h0000CDEF);
        scoreboard_load(3'b101, 105);
        scoreboard_load(3'b001, 105);

        scoreboard_store(3'b010, 111, 32'h89ABCDEF);
        scoreboard_load(3'b010, 111);
        scoreboard_load(3'b000, 111);
        scoreboard_load(3'b100, 111);

        // Randomized tests

        $display("\nRANDOMIZED TESTS:");

        for (i = 0; i < 50; i = i + 1) begin

            offset = $urandom_range(0, 800);
            width = $urandom_range(0, 2);
            random_data = $urandom(seed);

            case (width)

                0: begin
                    scoreboard_store(3'b000, offset, random_data);
                    scoreboard_load(3'b100, offset);
                    scoreboard_load(3'b000, offset);
                end

                1: begin
                    scoreboard_store(3'b001, offset, random_data);
                    scoreboard_load(3'b101, offset);
                    scoreboard_load(3'b001, offset);
                end

                2: begin
                    scoreboard_store(3'b010, offset, random_data);
                    scoreboard_load(3'b010, offset);
                end

            endcase
        end

        $display("\n==================================");
        $display(" SCOREBOARD SUMMARY");
        $display("==================================");

        $display("Transactions : %0d", transactions);
        $display("Read checks  : %0d", read_checks);
        $display("PASSED       : %0d", passed);
        $display("FAILED       : %0d", failed);

        if (failed == 0)
            $display("ALL SCOREBOARD TESTS PASSED!");
        else
            $display("SCOREBOARD TESTS FAILED!");

        $display("==================================");

        $finish;
    end

endmodule
