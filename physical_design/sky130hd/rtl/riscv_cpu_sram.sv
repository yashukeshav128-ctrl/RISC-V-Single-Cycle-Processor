`timescale 1ns/1ps

module riscv_cpu_sram (
    input  logic        clk,
    input  logic        reset,
    output logic [31:0] pc_out,
    output logic [31:0] instruction_out,
    output logic        illegal_instruction
);

    // ==================================================
    // ALU operation codes
    // ==================================================

    localparam ALU_ADD  = 4'd0;
    localparam ALU_SUB  = 4'd1;
    localparam ALU_AND  = 4'd2;
    localparam ALU_OR   = 4'd3;
    localparam ALU_XOR  = 4'd4;
    localparam ALU_SLL  = 4'd5;
    localparam ALU_SRL  = 4'd6;
    localparam ALU_SRA  = 4'd7;
    localparam ALU_SLT  = 4'd8;
    localparam ALU_SLTU = 4'd9;

    // ==================================================
    // CPU states
    // ==================================================

    localparam INIT_REQ     = 3'd0;
    localparam INIT_WAIT    = 3'd1;
    localparam INIT_RELEASE = 3'd2;
    localparam EXECUTE      = 3'd3;
    localparam MEM_WAIT     = 3'd4;
    localparam MEM_RELEASE  = 3'd5;

    logic [2:0] state;

    // ==================================================
    // CPU internal signals
    // ==================================================

    logic [31:0] pc;
    logic [31:0] next_pc;

    logic [31:0] instruction;
    logic [31:0] imm;

    logic [6:0] opcode;
    logic [6:0] funct7;

    logic [4:0] rd;
    logic [4:0] rs1;
    logic [4:0] rs2;

    logic [2:0] funct3;

    logic valid_instruction;

    logic reg_write;
    logic mem_read;
    logic mem_write;

    logic [31:0] rs1_data;
    logic [31:0] rs2_data;

    logic [31:0] alu_a;
    logic [31:0] alu_b;
    logic [31:0] alu_result;

    logic [3:0] alu_control;

    logic [31:0] alu_writeback;
    logic [31:0] writeback_data;

    logic [31:0] mem_data;

    logic branch_taken;

    logic [31:0] pc_plus4;
    logic [31:0] jalr_target;

    logic is_load;
    logic is_store;
    logic memory_instruction;

    // ==================================================
    // SRAM initialization
    // ==================================================

    logic [9:0] init_address;

    // ==================================================
    // SRAM controller interface
    // ==================================================

    logic controller_request;
    logic controller_write;
    logic controller_ready;

    logic [2:0] controller_funct3;

    logic [31:0] controller_address;
    logic [31:0] controller_write_data;

    // ==================================================
    // SRAM interface
    // ==================================================

    logic sram_enable;
    logic sram_write_enable;

    logic [9:0] sram_address;

    logic [7:0] sram_write_data;
    logic [7:0] sram_read_data;

    // ==================================================
    // Instruction memory
    // ==================================================

    assign pc_out = pc;

    assign instruction_out = instruction;

    instruction_memory u_imem (
        .address     (pc),
        .instruction (instruction)
    );

    // ==================================================
    // Instruction decoder
    // ==================================================

    instruction_decoder u_decoder (
        .instruction       (instruction),
        .opcode            (opcode),
        .rd                (rd),
        .rs1               (rs1),
        .rs2               (rs2),
        .funct3            (funct3),
        .funct7            (funct7),
        .valid_instruction (valid_instruction)
    );

    // ==================================================
    // Immediate generator
    // ==================================================

    immediate_generator u_imm (
        .instruction (instruction),
        .immediate   (imm)
    );

    // ==================================================
    // Register file
    // ==================================================

    register_file u_regfile (
        .clk        (clk),
        .reset      (reset),

        .rs1        (rs1),
        .rs2        (rs2),

        .rd         (rd),

        .write_data (writeback_data),
        .reg_write  (reg_write),

        .read_data1 (rs1_data),
        .read_data2 (rs2_data)
    );

    // ==================================================
    // ALU
    // ==================================================

    alu u_alu (
        .a             (alu_a),
        .b             (alu_b),

        .alu_control   (alu_control),

        .result        (alu_result),

        .zero          (),
        .less_signed   (),
        .less_unsigned ()
    );

    // ==================================================
    // SRAM behavioral model
    // ==================================================

    sram_1kb u_sram (
        .clk          (clk),

        .enable       (sram_enable),
        .write_enable (sram_write_enable),

        .address      (sram_address),

        .write_data   (sram_write_data),
        .read_data    (sram_read_data)
    );

    // ==================================================
    // SRAM controller
    // ==================================================

    sram_data_memory_controller u_sram_controller (

        .clk               (clk),
        .reset             (reset),

        .request           (controller_request),
        .mem_write         (controller_write),

        .funct3            (controller_funct3),

        .address           (controller_address),
        .write_data        (controller_write_data),

        .ready             (controller_ready),
        .read_data         (mem_data),

        .sram_enable       (sram_enable),
        .sram_write_enable (sram_write_enable),

        .sram_address      (sram_address),
        .sram_write_data   (sram_write_data),
        .sram_read_data    (sram_read_data)
    );

    // ==================================================
    // Instruction classification
    // ==================================================

    always @(*) begin

        is_load  = 1'b0;
        is_store = 1'b0;

        if (valid_instruction) begin

            if (opcode == 7'b0000011)
                is_load = 1'b1;

            if (opcode == 7'b0100011)
                is_store = 1'b1;

        end

    end

    assign memory_instruction = is_load || is_store;

    // ==================================================
    // CPU control and ALU selection
    // ==================================================

    always @(*) begin

        pc_plus4 = pc + 32'd4;

        alu_a = rs1_data;
        alu_b = rs2_data;

        alu_control = ALU_ADD;

        reg_write = 1'b0;

        mem_read  = 1'b0;
        mem_write = 1'b0;

        branch_taken = 1'b0;

        next_pc = pc_plus4;

        jalr_target = 32'd0;

        illegal_instruction = !valid_instruction;

        case (opcode)

            // ------------------------------------------
            // R-type instructions
            // ------------------------------------------

            7'b0110011: begin

                reg_write = valid_instruction;

                case (funct3)

                    3'b000:
                        alu_control =
                            (funct7 == 7'b0100000)
                            ? ALU_SUB : ALU_ADD;

                    3'b001: alu_control = ALU_SLL;

                    3'b010: alu_control = ALU_SLT;

                    3'b011: alu_control = ALU_SLTU;

                    3'b100: alu_control = ALU_XOR;

                    3'b101:
                        alu_control =
                            (funct7 == 7'b0100000)
                            ? ALU_SRA : ALU_SRL;

                    3'b110: alu_control = ALU_OR;

                    3'b111: alu_control = ALU_AND;

                    default: alu_control = ALU_ADD;

                endcase

            end

            // ------------------------------------------
            // I-type instructions
            // ------------------------------------------

            7'b0010011: begin

                reg_write = valid_instruction;

                alu_b = imm;

                case (funct3)

                    3'b000: alu_control = ALU_ADD;
                    3'b010: alu_control = ALU_SLT;
                    3'b011: alu_control = ALU_SLTU;
                    3'b100: alu_control = ALU_XOR;
                    3'b110: alu_control = ALU_OR;
                    3'b111: alu_control = ALU_AND;
                    3'b001: alu_control = ALU_SLL;

                    3'b101:
                        alu_control =
                            (funct7 == 7'b0100000)
                            ? ALU_SRA : ALU_SRL;

                    default: alu_control = ALU_ADD;

                endcase

            end

            // ------------------------------------------
            // Load instructions
            // ------------------------------------------

            7'b0000011: begin

                alu_b = imm;
                alu_control = ALU_ADD;

                mem_read = valid_instruction;

            end

            // ------------------------------------------
            // Store instructions
            // ------------------------------------------

            7'b0100011: begin

                alu_b = imm;
                alu_control = ALU_ADD;

                mem_write = valid_instruction;

            end

            // ------------------------------------------
            // Branch instructions
            // ------------------------------------------

            7'b1100011: begin

                alu_control = ALU_SUB;

                case (funct3)

                    3'b000:
                        branch_taken = (rs1_data == rs2_data);

                    3'b001:
                        branch_taken = (rs1_data != rs2_data);

                    3'b100:
                        branch_taken =
                            ($signed(rs1_data) < $signed(rs2_data));

                    3'b101:
                        branch_taken =
                            ($signed(rs1_data) >= $signed(rs2_data));

                    3'b110:
                        branch_taken = (rs1_data < rs2_data);

                    3'b111:
                        branch_taken = (rs1_data >= rs2_data);

                    default:
                        branch_taken = 1'b0;

                endcase

                if (valid_instruction && branch_taken)
                    next_pc = pc + imm;

            end

            // ------------------------------------------
            // JAL
            // ------------------------------------------

            7'b1101111: begin

                reg_write = valid_instruction;

                next_pc = pc + imm;

            end

            // ------------------------------------------
            // JALR
            // ------------------------------------------

            7'b1100111: begin

                reg_write = valid_instruction;

                jalr_target = (rs1_data + imm) & 32'hFFFFFFFE;

                next_pc = jalr_target;

            end

            // ------------------------------------------
            // LUI
            // ------------------------------------------

            7'b0110111: begin

                reg_write = valid_instruction;

            end

            // ------------------------------------------
            // AUIPC
            // ------------------------------------------

            7'b0010111: begin

                reg_write = valid_instruction;

            end

            // ------------------------------------------
            // FENCE
            // ------------------------------------------

            7'b0001111: begin

                reg_write = 1'b0;

            end

            // ------------------------------------------
            // ECALL / EBREAK
            // ------------------------------------------

            7'b1110011: begin

                reg_write = 1'b0;

            end

            default: begin

                reg_write = 1'b0;

                mem_read  = 1'b0;
                mem_write = 1'b0;

            end

        endcase

        if (!valid_instruction) begin

            reg_write = 1'b0;

            mem_read  = 1'b0;
            mem_write = 1'b0;

            next_pc = pc_plus4;

        end

        // ----------------------------------------------
        // Register writeback timing control
        // ----------------------------------------------

        if (is_load) begin

            reg_write =
                (state == MEM_WAIT) &&
                controller_ready &&
                valid_instruction;

        end

        else if (state != EXECUTE) begin

            reg_write = 1'b0;

        end

    end

    // ==================================================
    // Non-load writeback selection
    // ==================================================

    always @(*) begin

        case (opcode)

            7'b1101111,
            7'b1100111:

                alu_writeback = pc_plus4;

            7'b0110111:

                alu_writeback = imm;

            7'b0010111:

                alu_writeback = pc + imm;

            default:

                alu_writeback = alu_result;

        endcase

    end

    // ==================================================
    // Final writeback selection
    // ==================================================

    always @(*) begin

        if (is_load)
            writeback_data = mem_data;

        else
            writeback_data = alu_writeback;

    end

    // ==================================================
    // SRAM controller request generation
    // ==================================================

    always @(*) begin

        controller_request = 1'b0;

        controller_write = 1'b0;

        controller_funct3 = 3'b000;

        controller_address = 32'd0;

        controller_write_data = 32'd0;

        // ----------------------------------------------
        // SRAM initialization
        // ----------------------------------------------

        if ((state == INIT_REQ) || (state == INIT_WAIT)) begin

            controller_request = 1'b1;

            controller_write = 1'b1;

            controller_funct3 = 3'b000;

            controller_address = {22'd0, init_address};

            controller_write_data = 32'd0;

        end

        // ----------------------------------------------
        // CPU memory operation
        // ----------------------------------------------

        else if ((state == EXECUTE) && memory_instruction) begin

            controller_request = 1'b1;

            controller_write = is_store;

            controller_funct3 = funct3;

            controller_address = alu_result;

            controller_write_data = rs2_data;

        end

        else if (state == MEM_WAIT) begin

            controller_request = 1'b1;

            controller_write = is_store;

            controller_funct3 = funct3;

            controller_address = alu_result;

            controller_write_data = rs2_data;

        end

    end

    // ==================================================
    // Main CPU state machine
    // ==================================================

    always_ff @(posedge clk) begin

        if (reset) begin

            state <= INIT_REQ;

            pc <= 32'd0;

            init_address <= 10'd0;

        end

        else begin

            case (state)

                // --------------------------------------
                // Start SRAM initialization
                // --------------------------------------

                INIT_REQ: begin

                    state <= INIT_WAIT;

                end

                // --------------------------------------
                // Wait for SRAM initialization
                // --------------------------------------

                INIT_WAIT: begin

                    if (controller_ready)
                        state <= INIT_RELEASE;

                end

                // --------------------------------------
                // Release initialization request
                // --------------------------------------

                INIT_RELEASE: begin

                    if (init_address == 10'd1023) begin

                        state <= EXECUTE;

                        pc <= 32'd0;

                    end

                    else begin

                        init_address <= init_address + 10'd1;

                        state <= INIT_REQ;

                    end

                end

                // --------------------------------------
                // Execute instruction
                // --------------------------------------

                EXECUTE: begin

                    if (memory_instruction) begin

                        state <= MEM_WAIT;

                    end

                    else begin

                        pc <= next_pc;

                    end

                end

                // --------------------------------------
                // Wait for memory response
                // --------------------------------------

                MEM_WAIT: begin

                    if (controller_ready) begin

                        pc <= pc_plus4;

                        state <= MEM_RELEASE;

                    end

                end

                // --------------------------------------
                // Release memory request
                // --------------------------------------

                MEM_RELEASE: begin

                    state <= EXECUTE;

                end

                default: begin

                    state <= INIT_REQ;

                    pc <= 32'd0;

                    init_address <= 10'd0;

                end

            endcase

        end

    end

endmodule
