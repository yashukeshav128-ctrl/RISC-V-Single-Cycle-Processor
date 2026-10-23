`timescale 1ns/1ps

module data_memory(
    input  logic        clk,
    input  logic        reset,
    input  logic        mem_read,
    input  logic        mem_write,
    input  logic [2:0]  funct3,
    input  logic [31:0] address,
    input  logic [31:0] write_data,
    output logic [31:0] read_data
);

    logic [7:0] bytes [0:1023];

    integer i;

    // Synchronous writes: SB, SH, and SW
    always @(posedge clk) begin
        if (reset) begin
            for (i = 0; i < 1024; i = i + 1)
                bytes[i] <= 8'd0;
        end
        else if (mem_write && address < 32'd1024) begin
            case (funct3)

                // SB: Store Byte
	3'b000: begin
	    bytes[address[9:0]] <= write_data[7:0];
	end

                // SH: Store Halfword
                3'b001: begin
                    if (address <= 32'd1022) begin
                        bytes[address[9:0]]         <= write_data[7:0];
                        bytes[address[9:0] + 10'd1] <= write_data[15:8];
                    end
                end

                // SW: Store Word
                3'b010: begin
                    if (address <= 32'd1020) begin
                        bytes[address[9:0]]         <= write_data[7:0];
                        bytes[address[9:0] + 10'd1] <= write_data[15:8];
                        bytes[address[9:0] + 10'd2] <= write_data[23:16];
                        bytes[address[9:0] + 10'd3] <= write_data[31:24];
                    end
                end

                default: begin
                end

            endcase
        end
    end

    // Combinational reads: LB, LH, LW, LBU, and LHU
    always @(*) begin
        read_data = 32'd0;

        if (mem_read && address < 32'd1024) begin
            case (funct3)

                // LB: Load signed Byte
                3'b000: begin
                    read_data = {
                        {24{bytes[address[9:0]][7]}},
                        bytes[address[9:0]]
                    };
                end

                // LH: Load signed Halfword
                3'b001: begin
                    if (address <= 32'd1022) begin
                        read_data = {
                            {16{bytes[address[9:0] + 10'd1][7]}},
                            bytes[address[9:0] + 10'd1],
                            bytes[address[9:0]]
                        };
                    end
                end

                // LW: Load Word
                3'b010: begin
                    if (address <= 32'd1020) begin
                        read_data = {
                            bytes[address[9:0] + 10'd3],
                            bytes[address[9:0] + 10'd2],
                            bytes[address[9:0] + 10'd1],
                            bytes[address[9:0]]
                        };
                    end
                end

                // LBU: Load Unsigned Byte
                3'b100: begin
                    read_data = {24'd0, bytes[address[9:0]]};
                end

                // LHU: Load Unsigned Halfword
                3'b101: begin
                    if (address <= 32'd1022) begin
                        read_data = {
                            16'd0,
                            bytes[address[9:0] + 10'd1],
                            bytes[address[9:0]]
                        };
                    end
                end

                default: begin
                    read_data = 32'd0;
                end

            endcase
        end
    end

endmodule
