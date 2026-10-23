`timescale 1ns/1ps

module alu_tb;

logic [31:0] a;
logic [31:0] b;
logic [2:0]  alu_ctrl;
logic [31:0] result;

alu dut (
    .a(a),
    .b(b),
    .alu_ctrl(alu_ctrl),
    .result(result)
);

initial begin
    $display("Starting ALU tests");

    a = 10;
    b = 20;
    alu_ctrl = 3'b000;
    #10;
    $display("ADD: %0d + %0d = %0d", a, b, result);
    if (result !== 32'd30)
        $error("ADD test failed");

    a = 20;
    b = 10;
    alu_ctrl = 3'b001;
    #10;
    $display("SUB: %0d - %0d = %0d", a, b, result);
    if (result !== 32'd10)
        $error("SUB test failed");

    a = 12;
    b = 10;
    alu_ctrl = 3'b010;
    #10;
    $display("AND: %0d & %0d = %0d", a, b, result);
    if (result !== 32'd8)
        $error("AND test failed");

    a = 12;
    b = 10;
    alu_ctrl = 3'b011;
    #10;
    $display("OR: %0d | %0d = %0d", a, b, result);
    if (result !== 32'd14)
        $error("OR test failed");

    a = 12;
    b = 10;
    alu_ctrl = 3'b100;
    #10;
    $display("XOR: %0d ^ %0d = %0d", a, b, result);
    if (result !== 32'd6)
        $error("XOR test failed");

    $display("ALU tests completed");
    $finish;
end

endmodule
