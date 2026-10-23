#!/bin/bash

cd ~/riscv_uvm_project || exit 1

mkdir -p sim sim/logs

RTL=(
    rtl/alu.sv
    rtl/data_memory.sv
    rtl/immediate_generator.sv
    rtl/instruction_decoder.sv
    rtl/instruction_memory.sv
    rtl/program_counter.sv
    rtl/register_file.sv
    rtl/riscv_cpu.sv
)

TESTS=(
    alu_tb
    register_file_tb
    immediate_generator_tb
    instruction_decoder_tb
    program_counter_tb
    instruction_memory_tb
    data_memory_tb
    data_memory_edge_tb
    riscv_cpu_tb
    riscv_branch_tb
    jalr_verify_tb
    illegal_instruction_tb
    riscv_shift_tb
    riscv_slt_tb
riscv_logic_imm_tb
riscv_u_imm_tb
)

PASS=0
FAIL=0

for TB in "${TESTS[@]}"; do
    echo
    echo "========== TEST: $TB =========="

    COMPILE_LOG="sim/logs/${TB}_compile.log"
    SIM_LOG="sim/logs/${TB}.log"
    VVP_FILE="sim/${TB}.vvp"

    # Remove any old simulation executable.
    rm -f "$VVP_FILE"

    # Compile the testbench.
    if ! iverilog -g2012 -s "$TB" \
        -o "$VVP_FILE" \
        "${RTL[@]}" "tb/${TB}.sv" \
        >"$COMPILE_LOG" 2>&1; then

        cat "$COMPILE_LOG"
        echo "RESULT: COMPILE FAILED"
        FAIL=$((FAIL + 1))
        continue
    fi

    # Run the simulation.
    if ! vvp "$VVP_FILE" >"$SIM_LOG" 2>&1; then
        cat "$SIM_LOG"
        echo "RESULT: SIMULATION FAILED"
        FAIL=$((FAIL + 1))
        continue
    fi

    # Display this run's actual output.
    cat "$SIM_LOG"

    # Detect explicit failures and fatal errors.
    if grep -qiE '(^|[^[:alnum:]_])FATAL([^[:alnum:]_]|$)' "$SIM_LOG" ||
       grep -qiE 'Failed:[[:space:]]*[1-9][0-9]*|[1-9][0-9]* failed' "$SIM_LOG"; then

        echo "RESULT: TEST FAILURE DETECTED"
        FAIL=$((FAIL + 1))
        continue
    fi

    # Select the expected success marker.
    case "$TB" in
        alu_tb)
            MARKER="ALL ALU TESTS PASSED"
            ;;
        register_file_tb)
            MARKER="ALL REGISTER FILE TESTS PASSED"
            ;;
        immediate_generator_tb)
            MARKER="IMMEDIATE GENERATOR TESTS PASSED"
            ;;
        instruction_decoder_tb)
            MARKER="ALL INSTRUCTION DECODER TESTS PASSED"
            ;;
        program_counter_tb)
            MARKER="ALL PROGRAM COUNTER TESTS PASSED"
            ;;
        instruction_memory_tb)
            MARKER="ALL INSTRUCTION MEMORY TESTS PASSED"
            ;;
        data_memory_tb)
            MARKER="ALL DATA MEMORY TESTS PASSED"
            ;;
        data_memory_edge_tb)
            MARKER="DATA MEMORY EDGE TESTS PASSED"
            ;;
        riscv_cpu_tb)
            MARKER="RV32I EXTENDED SMOKE TESTS PASSED"
            ;;
        riscv_branch_tb)
            MARKER="ALL BRANCH TESTS PASSED"
            ;;
        jalr_verify_tb)
            MARKER="JALR VERIFICATION PASSED"
            ;;
        illegal_instruction_tb)
            MARKER="ILLEGAL INSTRUCTION TEST PASSED"
            ;;
        riscv_shift_tb)
            MARKER="SHIFT TESTS PASSED"
            ;;
        riscv_slt_tb)
            MARKER="SLT/SLTU TESTS PASSED"
            ;;
        riscv_logic_imm_tb) MARKER="LOGIC IMMEDIATE TESTS PASSED" ;;
        riscv_u_imm_tb) MARKER="LUI/AUIPC TESTS PASSED" ;;
        *)
            echo "RESULT: NO SUCCESS MARKER CONFIGURED"
            FAIL=$((FAIL + 1))
            continue
            ;;
    esac

    # Count a test as passed only when its marker exists.
    if grep -Fq "$MARKER" "$SIM_LOG"; then
        echo "RESULT: PASS"
        PASS=$((PASS + 1))
    else
        echo "RESULT: PASS MARKER MISSING"
        echo "Expected marker: $MARKER"
        FAIL=$((FAIL + 1))
    fi
done

echo
echo "========== REGRESSION SUMMARY =========="
echo "Passed tests: $PASS"
echo "Failed tests: $FAIL"
echo "Total tests:  ${#TESTS[@]}"

if [ "$FAIL" -ne 0 ]; then
    echo "REGRESSION STATUS: FAILED"
    exit 1
else
    echo "REGRESSION STATUS: PASSED"
    exit 0
fi
