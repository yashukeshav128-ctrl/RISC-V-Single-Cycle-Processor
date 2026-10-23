#!/bin/bash

cd ~/riscv_uvm_project || exit 1
mkdir -p sim

RTL="rtl/alu.sv rtl/data_memory.sv rtl/immediate_generator.sv rtl/instruction_decoder.sv rtl/instruction_memory.sv rtl/program_counter.sv rtl/register_file.sv rtl/riscv_cpu.sv"

PASS=0
FAIL=0

for TB in \
    alu_tb \
    register_file_tb \
    immediate_generator_tb \
    instruction_decoder_tb \
    program_counter_tb \
    instruction_memory_tb \
    data_memory_tb \
    data_memory_edge_tb \
    riscv_cpu_tb \
    riscv_branch_tb \
    jalr_verify_tb \
    illegal_instruction_tb
do
    echo
    echo "========== TEST: $TB =========="

    if iverilog -g2012 -s "$TB" -o "sim/${TB}.vvp" $RTL "tb/${TB}.sv"; then
        if vvp "sim/${TB}.vvp"; then
            if grep -qE 'FAILED|FAIL:|[0-9]+ failed' "sim/${TB}.log" 2>/dev/null; then
                echo "RESULT: CHECK LOG"
                FAIL=$((FAIL + 1))
            else
                echo "RESULT: SIMULATION EXITED SUCCESSFULLY"
                PASS=$((PASS + 1))
            fi
        else
            echo "RESULT: SIMULATION FAILED"
            FAIL=$((FAIL + 1))
        fi
    else
        echo "RESULT: COMPILATION FAILED"
        FAIL=$((FAIL + 1))
    fi
done

echo
echo "========== REGRESSION SUMMARY =========="
echo "Successful simulations: $PASS"
echo "Failed simulations:     $FAIL"
