`timescale 1ns/1ps

module sram_data_memory_controller (

    input  logic        clk,
    input  logic        reset,

    // CPU request interface
    input  logic        request,
    input  logic        mem_write,
    input  logic [2:0]  funct3,
    input  logic [31:0] address,
    input  logic [31:0] write_data,

    output logic        ready,
    output logic [31:0] read_data,

    // SRAM interface
    output logic        sram_enable,
    output logic        sram_write_enable,
    output logic [9:0]  sram_address,
    output logic [7:0]  sram_write_data,
    input  logic [7:0]  sram_read_data
);

    // ------------------------------------------------
    // FSM STATES
    // ------------------------------------------------

    typedef enum logic [2:0] {
        IDLE,
        READ_ISSUE,
        READ_CAPTURE,
        WRITE_ISSUE,
        RESPONSE
    } state_t;

    state_t state;

    // ------------------------------------------------
    // INTERNAL REGISTERS
    // ------------------------------------------------

    logic [31:0] address_reg;
    logic [31:0] write_data_reg;

    logic [2:0] funct3_reg;
    logic       mem_write_reg;

    logic [2:0] byte_count;
    logic [2:0] byte_index;

    logic [31:0] read_buffer;

    logic [2:0] requested_bytes;
    logic       operation_valid;

    logic [10:0] end_address;

    integer i;

    // ------------------------------------------------
    // REQUEST SIZE DECODING
    // ------------------------------------------------

    always_comb begin

        requested_bytes = 3'd0;
        operation_valid = 1'b0;

        if (mem_write) begin

            case (funct3)

                3'b000: begin
                    requested_bytes = 3'd1;
                    operation_valid = 1'b1;
                end

                3'b001: begin
                    requested_bytes = 3'd2;
                    operation_valid = 1'b1;
                end

                3'b010: begin
                    requested_bytes = 3'd4;
                    operation_valid = 1'b1;
                end

                default: begin
                    requested_bytes = 3'd0;
                    operation_valid = 1'b0;
                end

            endcase

        end

        else begin

            case (funct3)

                3'b000,
                3'b100: begin
                    requested_bytes = 3'd1;
                    operation_valid = 1'b1;
                end

                3'b001,
                3'b101: begin
                    requested_bytes = 3'd2;
                    operation_valid = 1'b1;
                end

                3'b010: begin
                    requested_bytes = 3'd4;
                    operation_valid = 1'b1;
                end

                default: begin
                    requested_bytes = 3'd0;
                    operation_valid = 1'b0;
                end

            endcase

        end

    end

    // ------------------------------------------------
    // ADDRESS BOUNDARY CHECK
    // ------------------------------------------------

    always_comb begin

        end_address =
            {1'b0, address[9:0]} +
            {8'd0, requested_bytes};

    end

    // ------------------------------------------------
    // SRAM CONTROL SIGNALS
    // ------------------------------------------------

    always_comb begin

        sram_enable       = 1'b0;
        sram_write_enable = 1'b0;

        sram_address      = 10'd0;
        sram_write_data   = 8'd0;

        case (state)

            READ_ISSUE: begin

                sram_enable = 1'b1;

                sram_address =
                    address_reg[9:0] + byte_index;

            end

            WRITE_ISSUE: begin

                sram_enable       = 1'b1;
                sram_write_enable = 1'b1;

                sram_address =
                    address_reg[9:0] + byte_index;

                sram_write_data =
                    write_data_reg[byte_index*8 +: 8];

            end

            default: begin

                sram_enable       = 1'b0;
                sram_write_enable = 1'b0;

            end

        endcase

    end

    // ------------------------------------------------
    // RESPONSE DATA FORMATTING
    // ------------------------------------------------

    always_comb begin

        read_data = 32'd0;

        case (funct3_reg)

            // LB
            3'b000: begin
                read_data =
                    {{24{read_buffer[7]}},
                      read_buffer[7:0]};
            end

            // LH
            3'b001: begin
                read_data =
                    {{16{read_buffer[15]}},
                      read_buffer[15:0]};
            end

            // LW
            3'b010: begin
                read_data = read_buffer;
            end

            // LBU
            3'b100: begin
                read_data =
                    {24'd0, read_buffer[7:0]};
            end

            // LHU
            3'b101: begin
                read_data =
                    {16'd0, read_buffer[15:0]};
            end

            default: begin
                read_data = 32'd0;
            end

        endcase

    end

    // ------------------------------------------------
    // READY SIGNAL
    // ------------------------------------------------

    always_comb begin

        ready = (state == RESPONSE);

    end

    // ------------------------------------------------
    // MAIN FSM
    // ------------------------------------------------

    always_ff @(posedge clk) begin

        if (reset) begin

            state          <= IDLE;

            address_reg    <= 32'd0;
            write_data_reg <= 32'd0;

            funct3_reg     <= 3'd0;
            mem_write_reg  <= 1'b0;

            byte_count     <= 3'd0;
            byte_index     <= 3'd0;

            read_buffer    <= 32'd0;

        end

        else begin

            case (state)

                // ------------------------------------
                // IDLE
                // ------------------------------------

                IDLE: begin

                    if (request) begin

                        address_reg    <= address;
                        write_data_reg <= write_data;

                        funct3_reg     <= funct3;
                        mem_write_reg  <= mem_write;

                        byte_index     <= 3'd0;
                        read_buffer    <= 32'd0;

                        if (
                            operation_valid &&
                            (address[31:10] == 22'd0) &&
                            (end_address <= 11'd1024)
                        ) begin

                            byte_count <= requested_bytes;

                            if (mem_write) begin

                                state <= WRITE_ISSUE;

                            end

                            else begin

                                state <= READ_ISSUE;

                            end

                        end

                        else begin

                            // Invalid request:
                            // Return zero without accessing SRAM.

                            byte_count <= 3'd0;
                            read_buffer <= 32'd0;

                            state <= RESPONSE;

                        end

                    end

                end

                // ------------------------------------
                // READ ISSUE
                // ------------------------------------

                READ_ISSUE: begin

                    // SRAM performs synchronous read
                    // at this clock edge.

                    state <= READ_CAPTURE;

                end

                // ------------------------------------
                // READ CAPTURE
                // ------------------------------------

                READ_CAPTURE: begin

                    read_buffer[byte_index*8 +: 8]
                        <= sram_read_data;

                    if (byte_index == byte_count - 1'b1) begin

                        state <= RESPONSE;

                    end

                    else begin

                        byte_index <= byte_index + 1'b1;

                        state <= READ_ISSUE;

                    end

                end

                // ------------------------------------
                // WRITE ISSUE
                // ------------------------------------

                WRITE_ISSUE: begin

                    // SRAM writes one byte at this
                    // clock edge.

                    if (byte_index == byte_count - 1'b1) begin

                        state <= RESPONSE;

                    end

                    else begin

                        byte_index <= byte_index + 1'b1;

                    end

                end

                // ------------------------------------
                // RESPONSE
                // ------------------------------------

                RESPONSE: begin

                    // Keep ready HIGH until requester
                    // releases the request.

                    if (!request) begin

                        state <= IDLE;

                    end

                end

                // ------------------------------------
                // DEFAULT
                // ------------------------------------

                default: begin

                    state <= IDLE;

                end

            endcase

        end

    end

endmodule
