module instruction_memory (
    input  logic [31:0] pc,
    output logic [31:0] instruction
);
    logic [31:0] memory [0:255];

    initial begin
        for (integer i = 0; i < 256; i = i + 1)
            memory[i] = 32'h00000013; // NOP

        memory[0]  = 32'h00500093; // ADDI x1, x0, 5
        memory[1]  = 32'h00200113; // ADDI x2, x0, 2
        memory[2]  = 32'h00209193; // SLLI x3, x1, 2       => 20
        memory[3]  = 32'h0021D213; // SRLI x4, x3, 2       => 5
        memory[4]  = 32'hFF000313; // ADDI x6, x0, -16
        memory[5]  = 32'h40235393; // SRAI x7, x6, 2       => -4
        memory[6]  = 32'h00209433; // SLL x8, x1, x2       => 20
        memory[7]  = 32'h002354B3; // SRL x9, x6, x2       => 0x3FFFFFFC
        memory[8]  = 32'h40235533; // SRA x10, x6, x2      => -4
        memory[9]  = 32'h03800593; // ADDI x11, x0, 56
        memory[10] = 32'h00058667; // JALR x12, 0(x11)     => target 56, link 44
        memory[11] = 32'h06300693; // skipped ADDI x13, x0, 99
        memory[12] = 32'h05800693; // skipped ADDI x13, x0, 88
        memory[14] = 32'h04D00713; // ADDI x14, x0, 77 at address 56
    end

    always_comb begin
        if (pc[1:0] == 2'b00 && pc[31:10] == 0)
            instruction = memory[pc[9:2]];
        else
            instruction = 32'h00000013;
    end
endmodule
