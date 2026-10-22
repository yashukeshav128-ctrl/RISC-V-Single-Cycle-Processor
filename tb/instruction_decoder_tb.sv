`timescale 1ns/1ps

module instruction_decoder_tb;

    logic [31:0] instruction;

    logic [6:0] opcode;
    logic [4:0] rd;
    logic [4:0] rs1;
    logic [4:0] rs2;
    logic [2:0] funct3;
    logic [6:0] funct7;
    logic valid_instruction;

    integer passed = 0;
    integer failed = 0;

    instruction_decoder dut (
        .instruction(instruction),
        .opcode(opcode),
        .rd(rd),
        .rs1(rs1),
        .rs2(rs2),
        .funct3(funct3),
        .funct7(funct7),
        .valid_instruction(valid_instruction)
    );

    initial begin

        // Test 1: ADD x3, x1, x2
        instruction = 32'h002081B3;
        #10;

        if (opcode === 7'b0110011 &&
            rd === 5'd3 &&
            rs1 === 5'd1 &&
            rs2 === 5'd2 &&
            funct3 === 3'b000 &&
            funct7 === 7'b0000000 &&
            valid_instruction === 1'b1) begin

            $display("PASS: ADD instruction decoded correctly");
            passed = passed + 1;
        end else begin
            $display("FAIL: ADD instruction decode");
            failed = failed + 1;
        end

        // Test 2: SUB x3, x1, x2
        instruction = 32'h402081B3;
        #10;

        if (opcode === 7'b0110011 &&
            rd === 5'd3 &&
            rs1 === 5'd1 &&
            rs2 === 5'd2 &&
            funct3 === 3'b000 &&
            funct7 === 7'b0100000 &&
            valid_instruction === 1'b1) begin

            $display("PASS: SUB instruction decoded correctly");
            passed = passed + 1;
        end else begin
            $display("FAIL: SUB instruction decode");
            failed = failed + 1;
        end

        // Test 3: ADDI x3, x1, 5
        instruction = 32'h00508193;
        #10;

        if (opcode === 7'b0010011 &&
            rd === 5'd3 &&
            rs1 === 5'd1 &&
            funct3 === 3'b000 &&
            valid_instruction === 1'b1) begin

            $display("PASS: ADDI instruction decoded correctly");
            passed = passed + 1;
        end else begin
            $display("FAIL: ADDI instruction decode");
            failed = failed + 1;
        end

        // Test 4: Unsupported instruction
        instruction = 32'hFFFFFFFF;
        #10;

        if (valid_instruction === 1'b0) begin
            $display("PASS: Unsupported instruction marked invalid");
            passed = passed + 1;
        end else begin
            $display("FAIL: Unsupported instruction marked valid");
            failed = failed + 1;
        end

        // Summary
        $display("-----------------------------------");
        $display("DECODER SUMMARY: %0d passed, %0d failed",
                 passed, failed);

        if (failed == 0)
            $display("ALL INSTRUCTION DECODER TESTS PASSED");
        else
            $display("INSTRUCTION DECODER TESTS FAILED");

        $finish;
    end

endmodule
