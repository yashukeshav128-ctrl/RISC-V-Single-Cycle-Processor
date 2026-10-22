`timescale 1ns/1ps

module alu_tb;

    logic [31:0] a, b;
    logic [3:0] alu_control;
    logic [31:0] result;
    logic zero, less_signed, less_unsigned;
    integer passed, failed;

    alu dut (
        .a(a),
        .b(b),
        .alu_control(alu_control),
        .result(result),
        .zero(zero),
        .less_signed(less_signed),
        .less_unsigned(less_unsigned)
    );

    task automatic check_result(
        input string test_name,
        input logic [31:0] expected
    );
        begin
            #10;
            if (result === expected) begin
                $display("PASS: %s | result = %h", test_name, result);
                passed = passed + 1;
            end else begin
                $display("FAIL: %s | expected = %h, got = %h",
                         test_name, expected, result);
                failed = failed + 1;
            end
        end
    endtask

    initial begin
        passed = 0;
        failed = 0;

        $display("================================");
        $display("ALU TESTS");
        $display("================================");

        // 0: ADD
        a = 10; b = 20; alu_control = 4'd0;
        check_result("ADD", 32'd30);

        // 1: SUB
        a = 20; b = 10; alu_control = 4'd1;
        check_result("SUB", 32'd10);

        // 2: AND
        a = 12; b = 10; alu_control = 4'd2;
        check_result("AND", 32'd8);

        // 3: OR
        a = 12; b = 10; alu_control = 4'd3;
        check_result("OR", 32'd14);

        // 4: XOR
        a = 12; b = 10; alu_control = 4'd4;
        check_result("XOR", 32'd6);

        // 5: Shift left
        a = 32'd3; b = 32'd2; alu_control = 4'd5;
        check_result("SLL", 32'd12);

        // 6: Logical shift right
        a = 32'd16; b = 32'd2; alu_control = 4'd6;
        check_result("SRL", 32'd4);

        // 7: Arithmetic shift right
        a = 32'hFFFFFFF0; b = 32'd2; alu_control = 4'd7;
        check_result("SRA", 32'hFFFFFFFC);

        // 8: Signed less-than
        a = 32'hFFFFFFFF; b = 32'd1; alu_control = 4'd8;
        check_result("SLT signed (-1 < 1)", 32'd1);

        // 9: Unsigned less-than
        a = 32'hFFFFFFFF; b = 32'd1; alu_control = 4'd9;
        check_result("SLTU unsigned", 32'd0);

        $display("--------------------------------");
        $display("ALU SUMMARY: %0d passed, %0d failed",
                 passed, failed);

        if (failed == 0)
            $display("ALL ALU TESTS PASSED");
        else
            $display("ALU TESTS FAILED");

        $finish;
    end

endmodule
