`timescale 1ns/1ps

module riscv_cpu_sram_random_tb;

    logic clk;
    logic reset;

    logic [31:0] pc_out;
    logic [31:0] instruction_out;
    logic illegal_instruction;

    integer i;
    integer j;
    integer timeout;
    integer passed;
    integer failed;
    integer transaction_count;

    integer data_value;
    integer offset_value;
    integer access_type;
    integer instruction_index;

    logic [31:0] expected [0:19];

    // -----------------------------------------
    // CPU DUT
    // -----------------------------------------

    riscv_cpu_sram dut (
        .clk                 (clk),
        .reset               (reset),
        .pc_out              (pc_out),
        .instruction_out     (instruction_out),
        .illegal_instruction (illegal_instruction)
    );

    // -----------------------------------------
    // Clock generation
    // -----------------------------------------

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // -----------------------------------------
    // Instruction encoding functions
    // -----------------------------------------

    function automatic [31:0] encode_addi(
        input integer imm
    );
        encode_addi = {
            imm[11:0],
            5'd0,
            3'b000,
            5'd2,
            7'h13
        };
    endfunction

    function automatic [31:0] encode_store(
        input integer imm,
        input logic [2:0] funct3
    );
        encode_store = {
            imm[11:5],
            5'd2,
            5'd1,
            funct3,
            imm[4:0],
            7'h23
        };
    endfunction

    function automatic [31:0] encode_load(
        input integer imm,
        input logic [2:0] funct3,
        input logic [4:0] rd
    );
        encode_load = {
            imm[11:0],
            5'd1,
            funct3,
            rd,
            7'h03
        };
    endfunction

    // -----------------------------------------
    // Result checker
    // -----------------------------------------

    task automatic check(
        input logic condition,
        input string message
    );
    begin
        if (condition) begin
            $display("PASS: %s", message);
            passed = passed + 1;
        end
        else begin
            $display("FAIL: %s", message);
            failed = failed + 1;
        end
    end
    endtask

    // -----------------------------------------
    // Transaction monitor
    // -----------------------------------------

    always @(posedge clk) begin
        if (!reset &&
            dut.state == 3'd3 &&
            dut.memory_instruction) begin

            transaction_count = transaction_count + 1;
        end
    end

    // -----------------------------------------
    // Main test
    // -----------------------------------------

    initial begin

        reset = 1;

        passed = 0;
        failed = 0;
        transaction_count = 0;

        instruction_index = 0;

        $display("\n======================================");
        $display(" RANDOMIZED SRAM VERIFICATION");
        $display("======================================\n");

        // -------------------------------------
        // Initialize instruction memory
        // -------------------------------------

        for (i = 0; i < 256; i = i + 1)
            dut.u_imem.memory[i] = 32'h00000013;

        // x1 = 256: SRAM base address
        dut.u_imem.memory[0] = 32'h10000093;

        instruction_index = 1;

        // -------------------------------------
        // Generate 20 randomized operations
        // -------------------------------------

        $display("Generating randomized memory operations...\n");

        for (i = 0; i < 20; i = i + 1) begin

            // Random signed 12-bit source value
            data_value = $urandom_range(0, 4095) - 2048;

            // Each operation uses a separate 8-byte region.
            // Additional offset introduces unaligned accesses.
            offset_value = (i * 8) + $urandom_range(0, 3);

            // Random access type:
            // 0 = BYTE
            // 1 = HALFWORD
            // 2 = WORD
            access_type = $urandom_range(0, 2);

            // ADDI x2, x0, data_value
            dut.u_imem.memory[instruction_index] =
                encode_addi(data_value);

            instruction_index = instruction_index + 1;

            case (access_type)

                // BYTE
                0: begin

                    // SB x2, offset(x1)
                    dut.u_imem.memory[instruction_index] =
                        encode_store(offset_value, 3'b000);

                    instruction_index = instruction_index + 1;

                    // LBU destination, offset(x1)
                    dut.u_imem.memory[instruction_index] =
                        encode_load(
                            offset_value,
                            3'b100,
                            5'(i + 3)
                        );

                    expected[i] = data_value & 32'h000000FF;

                end

                // HALFWORD
                1: begin

                    // SH x2, offset(x1)
                    dut.u_imem.memory[instruction_index] =
                        encode_store(offset_value, 3'b001);

                    instruction_index = instruction_index + 1;

                    // LHU destination, offset(x1)
                    dut.u_imem.memory[instruction_index] =
                        encode_load(
                            offset_value,
                            3'b101,
                            5'(i + 3)
                        );

                    expected[i] = data_value & 32'h0000FFFF;

                end

                // WORD
                2: begin

                    // SW x2, offset(x1)
                    dut.u_imem.memory[instruction_index] =
                        encode_store(offset_value, 3'b010);

                    instruction_index = instruction_index + 1;

                    // LW destination, offset(x1)
                    dut.u_imem.memory[instruction_index] =
                        encode_load(
                            offset_value,
                            3'b010,
                            5'(i + 3)
                        );

                    expected[i] = data_value;

                end

            endcase

            instruction_index = instruction_index + 1;

            $display(
                "OP %0d: TYPE=%0d ADDRESS=%0d DATA=%08h EXPECTED=%08h",
                i,
                access_type,
                256 + offset_value,
                data_value,
                expected[i]
            );

        end

        // End program with JAL x0, 0
        dut.u_imem.memory[instruction_index] = 32'h0000006F;

        $display("\nTotal randomized operations: 20");
        $display("Expected memory transactions: 40");

        // -------------------------------------
        // Reset and start CPU
        // -------------------------------------

        repeat (3) @(posedge clk);
        #1;
        reset = 0;

        $display("\nWaiting for SRAM initialization and execution...\n");

        // Wait until CPU reaches the final JAL.
        timeout = 0;

        while (pc_out != (instruction_index * 4) &&
               timeout < 15000) begin

            @(negedge clk);
            timeout = timeout + 1;

        end

        #1;

        check(
            pc_out == (instruction_index * 4),
            "CPU completed randomized program"
        );

        // -------------------------------------
        // Wait for final controller release
        // -------------------------------------

        timeout = 0;

        while (dut.u_sram_controller.state != 3'd0 &&
               timeout < 20) begin

            @(negedge clk);
            timeout = timeout + 1;

        end

        check(
            dut.u_sram_controller.state == 3'd0,
            "SRAM controller returned to IDLE"
        );

        // -------------------------------------
        // Verify randomized load results
        // -------------------------------------

        $display("\nRANDOMIZED REGISTER VERIFICATION:");

        for (i = 0; i < 20; i = i + 1) begin

            check(
                dut.u_regfile.regs[i + 3] === expected[i],
                $sformatf(
                    "Random operation %0d: x%0d expected=%08h actual=%08h",
                    i,
                    i + 3,
                    expected[i],
                    dut.u_regfile.regs[i + 3]
                )
            );

        end

        // -------------------------------------
        // Verify transaction count
        // -------------------------------------

        $display("\nTRANSACTION VERIFICATION:");

        $display(
            "Transactions detected: %0d",
            transaction_count
        );

        check(
            transaction_count == 40,
            "Exactly 40 memory transactions detected"
        );

        // -------------------------------------
        // Verify CPU status
        // -------------------------------------

        check(
            illegal_instruction == 1'b0,
            "No illegal instruction detected"
        );

        check(
            dut.state == 3'd3,
            "CPU remains in execution state"
        );

        // -------------------------------------
        // Final report
        // -------------------------------------

        $display("\n======================================");
        $display(" RANDOMIZED SRAM TEST SUMMARY");
        $display("======================================");

        $display("PASSED : %0d", passed);
        $display("FAILED : %0d", failed);

        if (failed == 0)
            $display("ALL RANDOMIZED SRAM TESTS PASSED!");
        else
            $display("RANDOMIZED SRAM TESTS FAILED!");

        $display("======================================\n");

        $finish;

    end

endmodule
