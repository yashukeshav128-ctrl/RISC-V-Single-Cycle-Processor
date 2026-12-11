
`timescale 1ns/1ps

interface riscv_uvm_if(input logic clk);
    logic reset;
    logic done;
    logic [31:0] observed_reg;
    logic [31:0] pc;
    logic [31:0] instruction;
endinterface


package riscv_uvm_pkg;

    import uvm_pkg::*;

    `uvm_analysis_imp_decl(_result)

    class riscv_cpu_test extends uvm_test;

        `uvm_component_utils(riscv_cpu_test)

        virtual riscv_uvm_if vif;

        function new(
            string name = "riscv_cpu_test",
            uvm_component parent = null
        );
            super.new(name, parent);
        endfunction

        function void build_phase(uvm_phase phase);
            super.build_phase(phase);

            if (!uvm_config_db#(virtual riscv_uvm_if)::get(
                    this, "", "vif", vif)) begin
                `uvm_fatal("NOVIF",
                    "Virtual interface was not configured")
            end
        endfunction

        task run_phase(uvm_phase phase);
            phase.raise_objection(this);

            `uvm_info("CPU_UVM",
                "Starting RISC-V CPU ADDI test",
                UVM_LOW)

            // Wait for the top-level testbench to finish.
            wait (vif.done === 1'b1);

            `uvm_info("CPU_UVM",
                $sformatf(
                    "Register x1 value = 0x%08h",
                    vif.observed_reg
                ),
                UVM_LOW)

            if (vif.observed_reg == 32'd5) begin
                `uvm_info("CPU_UVM",
                    "PASS: ADDI wrote 5 into register x1",
                    UVM_LOW)
            end
            else begin
                `uvm_error("CPU_UVM",
                    $sformatf(
                        "FAIL: Expected x1=5, received 0x%08h",
                        vif.observed_reg
                    ))
            end

            phase.drop_objection(this);
        endtask

    endclass

endpackage


module riscv_uvm_tb;

    import uvm_pkg::*;
    import riscv_uvm_pkg::*;

    logic clk = 1'b0;

    riscv_uvm_if uvm_if(clk);

    riscv_cpu dut (
        .clk(clk),
        .reset(uvm_if.reset),
        .pc_out(uvm_if.pc),
        .instruction_out(uvm_if.instruction),
        .illegal_instruction()
    );

    // 10 ns clock period.
    always #5 clk = ~clk;

    // Set up the UVM test and virtual interface.
    initial begin
        uvm_if.reset = 1'b1;
        uvm_if.done = 1'b0;
        uvm_if.observed_reg = 32'd0;

        uvm_config_db#(virtual riscv_uvm_if)::set(
            null, "*", "vif", uvm_if
        );

        run_test("riscv_cpu_test");
    end

    // This initial test uses the same hierarchical memory access
    // approach as the existing directed CPU testbenches.
    initial begin

        // Allow time for the DUT to initialize.
        #1;

        // Fill instruction memory with NOPs.
        for (integer i = 0; i < 256; i = i + 1)
            dut.u_imem.memory[i] = 32'h00000013;

        // ADDI x1, x0, 5
        dut.u_imem.memory[0] = 32'h00500093;

        // Apply reset for two rising clock edges.
        repeat (2) @(posedge clk);
        #1;
        uvm_if.reset = 1'b0;

        // Allow the instruction to execute.
        repeat (4) @(posedge clk);
        #1;

        // Read the result for the UVM test to check.
        uvm_if.observed_reg = dut.u_regfile.regs[1];

        `uvm_info("CPU_TB",
            $sformatf(
                "PC=0x%08h Instruction=0x%08h x1=0x%08h",
                uvm_if.pc,
                uvm_if.instruction,
                uvm_if.observed_reg
            ),
            UVM_LOW)

        uvm_if.done = 1'b1;
    end

endmodule

