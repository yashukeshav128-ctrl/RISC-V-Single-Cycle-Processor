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
)

PASS=0
FAIL=0

for TB in "${TESTS[@]}"; do
    echo
    echo "========== TEST: $TB =========="

    COMPILE_LOG="sim/logs/${TB}_compile.log"
    SIM_LOG="sim/logs/${TB}.log"
    VVP_FILE="sim/${TB}.vvp"

    # Remove any old simulation executable to avoid stale results.
    rm -f "$VVP_FILE"

    # Compile and save compiler output.
    if ! iverilog -g2012 -s "$TB" \
        -o "$VVP_FILE" \
        "${RTL[@]}" "tb/${TB}.sv" >"$COMPILE_LOG" 2>&1; then

        cat "$COMPILE_LOG"
        echo "RESULT: COMPILE FAILED"
        FAIL=$((FAIL + 1))
        continue
    fi

    # Run only after successful compilation.
    if ! vvp "$VVP_FILE" >"$SIM_LOG" 2>&1; then
        cat "$SIM_LOG"
        echo "RESULT: SIMULATION FAILED"
        FAIL=$((FAIL + 1))
        continue
    fi

    # Display the actual output from this run.
    cat "$SIM_LOG"

    # Detect explicit failure messages.
# Detect explicit failure messages.
    # Detect fatal simulator errors or a nonzero test failure count.
    if grep -qiE '(^|[^[:alnum:]_])FATAL([^[:alnum:]_]|$)' "$SIM_LOG" ||
       grep -qiE '[1-9][0-9]* failed' "$SIM_LOG"; then
        echo "RESULT: TEST FAILURE DETECTED"
        grep -niE 'FATAL|[1-9][0-9]* failed' "$SIM_LOG" || true
        FAIL=$((FAIL + 1))
        continue
    fi
    # Require a success marker specific to each testbench.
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
    esac

    if grep -Fq "$MARKER" "$SIM_LOG"; then
        echo "RESULT: PASS"
        PASS=$((PASS + 1))
    else
        echo "RESULT: PASS MARKER MISSING"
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
