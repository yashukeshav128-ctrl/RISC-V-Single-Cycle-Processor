`timescale 1ns/1ps

module riscv_cpu_sram_advanced_tb;

    logic clk;
    logic reset;

    logic [31:0] pc_out;
    logic [31:0] instruction_out;
    logic illegal_instruction;

    integer pass_count = 0;
    integer fail_count = 0;

    integer memory_transactions = 0;
    integer sram_write_count = 0;
    integer pc_stall_checks = 0;

    integer i;

    logic [31:0] held_pc;

    // ================================================
    // DUT
    // ================================================

    riscv_cpu_sram dut (
        .clk(clk),
        .reset(reset),
        .pc_out(pc_out),
        .instruction_out(instruction_out),
        .illegal_instruction(illegal_instruction)
    );

    // ================================================
    // Clock
    // ================================================

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // ================================================
    // Instruction encoders
    // ================================================

    function automatic [31:0] enc_i(
        input integer imm,
        input integer rs1,
        input integer funct3,
        input integer rd,
        input integer opcode
    );
        enc_i = {
            imm[11:0],
            rs1[4:0],
            funct3[2:0],
            rd[4:0],
            opcode[6:0]
        };
    endfunction

    function automatic [31:0] enc_s(
        input integer imm,
        input integer rs2,
        input integer rs1,
        input integer funct3
    );
        enc_s = {
            imm[11:5],
            rs2[4:0],
            rs1[4:0],
            funct3[2:0],
            imm[4:0],
            7'b0100011
        };
    endfunction

    // ================================================
    // Checking tasks
    // ================================================

    task automatic check_reg(
        input integer reg_num,
        input logic [31:0] expected,
        input string test_name
    );
    begin
        if (dut.u_regfile.regs[reg_num] === expected) begin

            $display(
                "PASS: %s | x%0d = %h",
                test_name,
                reg_num,
                dut.u_regfile.regs[reg_num]
            );

            pass_count = pass_count + 1;

        end
        else begin

            $display(
                "FAIL: %s | x%0d | Expected=%h Actual=%h",
                test_name,
                reg_num,
                expected,
                dut.u_regfile.regs[reg_num]
            );

            fail_count = fail_count + 1;

        end
    end
    endtask


    task automatic check_sram_byte(
        input integer address,
        input logic [7:0] expected,
        input string test_name
    );
    begin
        if (dut.u_sram.memory[address] === expected) begin

            $display(
                "PASS: %s | SRAM[%0d] = %h",
                test_name,
                address,
                dut.u_sram.memory[address]
            );

            pass_count = pass_count + 1;

        end
        else begin

            $display(
                "FAIL: %s | SRAM[%0d] | Expected=%h Actual=%h",
                test_name,
                address,
                expected,
                dut.u_sram.memory[address]
            );

            fail_count = fail_count + 1;

        end
    end
    endtask


    // ================================================
    // CPU transaction monitor
    // ================================================

    always @(posedge clk) begin

        if (!reset) begin

            // Count CPU memory instructions.
            if ((dut.state == 3'd3) &&
                dut.memory_instruction) begin

                memory_transactions =
                    memory_transactions + 1;

            end

            // Count actual SRAM byte writes.
            // Ignore the initial 1024-byte clearing operation.

            if ((dut.state == 3'd4) &&
                dut.sram_enable &&
                dut.sram_write_enable) begin

                sram_write_count =
                    sram_write_count + 1;

            end

            // Verify PC remains stable during wait states
            // when the controller has not responded.

            if ((dut.state == 3'd4) &&
                !dut.controller_ready) begin

                held_pc = pc_out;

                #1;

                if (pc_out !== held_pc) begin

                    $display(
                        "FAIL: PC changed during memory wait"
                    );

                    fail_count = fail_count + 1;

                end
                else begin

                    pc_stall_checks =
                        pc_stall_checks + 1;

                end

            end

        end

    end


    // ================================================
    // Main test
    // ================================================

    initial begin

        reset = 1'b1;

        // Initialize instruction memory with NOPs.

        for (i = 0; i < 256; i = i + 1) begin
            dut.u_imem.memory[i] = 32'h00000013;
        end

        // ============================================
        // PROGRAM
        // ============================================

        // 0: ADDI x1, x0, 256
        dut.u_imem.memory[0] =
            enc_i(256, 0, 0, 1, 7'b0010011);

        // 1: ADDI x2, x0, 17
        dut.u_imem.memory[1] =
            enc_i(17, 0, 0, 2, 7'b0010011);

        // 2: SB x2, 0(x1)
        dut.u_imem.memory[2] =
            enc_s(0, 2, 1, 0);

        // 3: LBU x3, 0(x1)
        dut.u_imem.memory[3] =
            enc_i(0, 1, 4, 3, 7'b0000011);

        // 4: ADDI x4, x0, 547 (0x223)
        dut.u_imem.memory[4] =
            enc_i(547, 0, 0, 4, 7'b0010011);

        // 5: SH x4, 1(x1) -- unaligned
        dut.u_imem.memory[5] =
            enc_s(1, 4, 1, 1);

        // 6: LHU x5, 1(x1)
        dut.u_imem.memory[6] =
            enc_i(1, 1, 5, 5, 7'b0000011);

        // 7: ADDI x6, x0, 837 (0x345)
        dut.u_imem.memory[7] =
            enc_i(837, 0, 0, 6, 7'b0010011);

        // 8: SW x6, 3(x1) -- unaligned
        dut.u_imem.memory[8] =
            enc_s(3, 6, 1, 2);

        // 9: LW x7, 3(x1)
        dut.u_imem.memory[9] =
            enc_i(3, 1, 2, 7, 7'b0000011);

        // 10: LW x8, 3(x1) -- consecutive read
        dut.u_imem.memory[10] =
            enc_i(3, 1, 2, 8, 7'b0000011);

        // 11: SW x8, 8(x1) -- store after load
        dut.u_imem.memory[11] =
            enc_s(8, 8, 1, 2);

        // 12: LW x9, 8(x1)
        dut.u_imem.memory[12] =
            enc_i(8, 1, 2, 9, 7'b0000011);

        // 13: ADDI x10, x0, 77
        dut.u_imem.memory[13] =
            enc_i(77, 0, 0, 10, 7'b0010011);

        // 14: BEQ x0, x0, 0
        // Infinite loop to stop further execution.
        dut.u_imem.memory[14] =
            32'h00000063;

        // ============================================
        // RESET RELEASE
        // ============================================

        repeat (3) @(posedge clk);

        @(negedge clk);

        reset = 1'b0;

        $display("\n========================================");
        $display(" ADVANCED SRAM CPU VERIFICATION");
        $display("========================================");

        // Wait for initialization to finish.
        wait (
            (dut.state == 3'd3) &&
            (pc_out == 32'd0)
        );

        $display("PASS: SRAM initialization completed");

        // Wait until the CPU reaches the final loop.
        wait (
            (pc_out == 32'd56) &&
            (dut.state == 3'd3)
        );

        // Allow the branch to execute.
        repeat (5) @(posedge clk);

        #2;

        // ============================================
        // REGISTER VERIFICATION
        // ============================================

        $display("\n------------ REGISTER TESTS ------------");

        check_reg(1, 32'd256, "Base address");

        check_reg(2, 32'd17, "Store source");

        check_reg(3, 32'd17, "SB followed by LBU");

        check_reg(4, 32'd547, "Halfword source");

        check_reg(5, 32'd547, "Unaligned SH followed by LHU");

        check_reg(6, 32'd837, "Word source");

        check_reg(7, 32'd837, "Unaligned SW followed by LW");

        check_reg(8, 32'd837, "Consecutive LW");

        check_reg(9, 32'd837, "LW after SW");

        check_reg(10, 32'd77, "Final instruction");

        // ============================================
        // SRAM CONTENT VERIFICATION
        // ============================================

        $display("\n------------ SRAM BYTE TESTS ------------");

        // Address 256: SB
        check_sram_byte(256, 8'h11, "SB byte");

        // Addresses 257-258: SH
        check_sram_byte(257, 8'h23, "SH low byte");

        check_sram_byte(258, 8'h02, "SH high byte");

        // Addresses 259-262: SW
        check_sram_byte(259, 8'h45, "SW byte 0");

        check_sram_byte(260, 8'h03, "SW byte 1");

        check_sram_byte(261, 8'h00, "SW byte 2");

        check_sram_byte(262, 8'h00, "SW byte 3");

        // Addresses 264-267: second SW
        check_sram_byte(264, 8'h45, "Second SW byte 0");

        check_sram_byte(265, 8'h03, "Second SW byte 1");

        check_sram_byte(266, 8'h00, "Second SW byte 2");

        check_sram_byte(267, 8'h00, "Second SW byte 3");

        // ============================================
        // TRANSACTION MONITOR RESULTS
        // ============================================

        $display("\n------------ TRANSACTION MONITOR ------------");

        $display(
            "Memory transactions detected : %0d",
            memory_transactions
        );

        $display(
            "SRAM byte writes detected    : %0d",
            sram_write_count
        );

        $display(
            "PC stall checks              : %0d",
            pc_stall_checks
        );

        // Expected CPU memory transactions:
        // SB, LBU, SH, LHU, SW, LW, LW, SW, LW = 9

        if (memory_transactions == 9) begin

            $display("PASS: Exactly 9 memory transactions");

            pass_count = pass_count + 1;

        end
        else begin

            $display("FAIL: Expected 9 memory transactions");

            fail_count = fail_count + 1;

        end

        // Expected byte writes:
        // SB = 1, SH = 2, SW = 4, SW = 4
        // Total = 11

        if (sram_write_count == 11) begin

            $display("PASS: Exactly 11 SRAM byte writes");

            pass_count = pass_count + 1;

        end
        else begin

            $display("FAIL: Expected 11 SRAM byte writes");

            fail_count = fail_count + 1;

        end

        if (pc_stall_checks > 0) begin

            $display("PASS: CPU PC stall verified");

            pass_count = pass_count + 1;

        end
        else begin

            $display("FAIL: No PC stall checks detected");

            fail_count = fail_count + 1;

        end

        // ============================================
        // FINAL REPORT
        // ============================================

        $display("\n========================================");
        $display(" ADVANCED SRAM CPU TEST SUMMARY");
        $display("========================================");

        $display("PASSED : %0d", pass_count);

        $display("FAILED : %0d", fail_count);

        if (fail_count == 0) begin

            $display("\nALL ADVANCED SRAM TESTS PASSED!");

        end
        else begin

            $display("\nADVANCED SRAM TESTS FAILED!");

        end

        $display("========================================");

        $finish;

    end


    // ================================================
    // Simulation timeout
    // ================================================

    initial begin

        #200000;

        $display("ERROR: ADVANCED TEST TIMEOUT");

        $finish;

    end

endmodule
