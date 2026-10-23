module instruction_memory (
    input  logic [31:0] pc,
    output logic [31:0] instruction
);

    logic [31:0] memory [0:255];

    initial begin
        for (integer i = 0; i < 256; i = i + 1)
            memory[i] = 32'h00000013; // NOP

        memory[0] = 32'h00500093; // ADDI x1, x0, 5
        memory[1] = 32'h008000EF; // JAL x1, 8
        memory[2] = 32'h00100113; // Skipped: ADDI x2, x0, 1
        memory[3] = 32'h00900113; // ADDI x2, x0, 9
    end

    always_comb begin
        if (pc[1:0] == 2'b00 && pc[31:10] == 0)
            instruction = memory[pc[9:2]];
        else
            instruction = 32'h00000013;
    end

endmodule
