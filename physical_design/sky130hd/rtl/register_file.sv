`timescale 1ns/1ps
module register_file(
    input logic clk, reset,
    input logic [4:0] rs1, rs2, rd,
    input logic [31:0] write_data,
    input logic reg_write,
    output logic [31:0] read_data1, read_data2
);
    logic [31:0] regs [0:31];
    integer i;
    always_ff @(posedge clk) begin
        if (reset) begin
            for (i=0; i<32; i=i+1) regs[i] <= 32'd0;
        end else if (reg_write && rd != 0) begin
            regs[rd] <= write_data;
        end
    end
    always_comb begin
        read_data1 = (rs1 == 0) ? 32'd0 : regs[rs1];
        read_data2 = (rs2 == 0) ? 32'd0 : regs[rs2];
    end
endmodule
