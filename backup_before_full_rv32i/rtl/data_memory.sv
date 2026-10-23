module data_memory (
    input  logic        clk,
    input  logic        mem_read,
    input  logic        mem_write,
    input  logic [31:0] address,
    input  logic [31:0] write_data,
    output logic [31:0] read_data
);

    logic [31:0] memory [0:255];

    // Initialize memory for simulation
    initial begin
        for (integer i = 0; i < 256; i = i + 1)
            memory[i] = 32'b0;
    end

    // Synchronous memory write
    always_ff @(posedge clk) begin
        if (mem_write && address[1:0] == 2'b00 &&
            address[31:10] == 0)
            memory[address[9:2]] <= write_data;
    end

    // Asynchronous memory read
    always_comb begin
        if (mem_read && address[1:0] == 2'b00 &&
            address[31:10] == 0)
            read_data = memory[address[9:2]];
        else
            read_data = 32'b0;
    end

endmodule
