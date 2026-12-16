`timescale 1ns/1ps

module instruction_memory(
    input  logic [31:0] address,
    output logic [31:0] instruction
);

    logic [31:0] memory [0:255];
    integer i;

    initial begin

        for (i = 0; i < 256; i = i + 1)
            memory[i] = 32'h00000013;

        // Initialize test data and loop counter
        memory[0]  = 32'h05A00093; // ADDI x1, x0, 90
        memory[1]  = 32'h00000113; // ADDI x2, x0, 0
        memory[2]  = 32'h00400213; // ADDI x4, x0, 4

        // SRAM store and load
        memory[3]  = 32'h00112023; // SW x1, 0(x2)
        memory[4]  = 32'h00012183; // LW x3, 0(x2)

        // Compare loaded data
        memory[5]  = 32'h00308463; // BEQ x1, x3, +8
        memory[6]  = 32'hFFFFFFFF; // Failure: illegal instruction

        // Increment address and loop counter
        memory[7]  = 32'h00410113; // ADDI x2, x2, 4
        memory[8]  = 32'hFFF20213; // ADDI x4, x4, -1
        memory[9]  = 32'hFE4014E3; // BNE x4, x0, -24

        // Successful completion
        memory[10] = 32'h0000006F; // JAL x0, 0

    end

    always_comb begin

        if (address[1:0] != 0 || address[31:10] != 0)
            instruction = 32'h00000013;
        else
            instruction = memory[address[9:2]];

    end

endmodule
