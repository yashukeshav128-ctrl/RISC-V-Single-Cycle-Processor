#!/bin/bash

# ==========================================
# SRAM AUTOMATED REGRESSION TEST RUNNER
# ==========================================

ROOT_DIR="$(pwd)"
SIM_DIR="$ROOT_DIR/sim"
REPORT_DIR="$ROOT_DIR/sram_experiment/reports"

mkdir -p "$SIM_DIR"
mkdir -p "$REPORT_DIR"

REPORT="$REPORT_DIR/regression_report.txt"

PASS_COUNT=0
FAIL_COUNT=0
TOTAL_COUNT=0

RTL="$ROOT_DIR/rtl"
SRAM_RTL="$ROOT_DIR/sram_experiment/rtl"
TB="$ROOT_DIR/sram_experiment/tb"
INT_TB="$ROOT_DIR/sram_experiment/integration"

echo "=========================================="
echo "       SRAM AUTOMATED REGRESSION"
echo "=========================================="

echo "Started: $(date)" > "$REPORT"
echo "" >> "$REPORT"

# ------------------------------------------
# FUNCTION TO RUN A TEST
# ------------------------------------------

run_test() {

    TEST_NAME="$1"
    TOP_MODULE="$2"
    shift 2

    SOURCES=("$@")

    TOTAL_COUNT=$((TOTAL_COUNT + 1))

    echo ""
    echo "------------------------------------------"
    echo "TEST: $TEST_NAME"
    echo "------------------------------------------"

    EXECUTABLE="$SIM_DIR/${TOP_MODULE}.vvp"
    LOG="$REPORT_DIR/${TOP_MODULE}.log"

    # Compile

    if ! iverilog -g2012 -s "$TOP_MODULE" \
        -o "$EXECUTABLE" "${SOURCES[@]}" \
        > "$LOG" 2>&1; then

        echo "COMPILE FAILED: $TEST_NAME"

        FAIL_COUNT=$((FAIL_COUNT + 1))

        echo "FAIL - $TEST_NAME (Compilation)" >> "$REPORT"

        cat "$LOG"

        return
    fi

    # Execute

    if ! vvp "$EXECUTABLE" >> "$LOG" 2>&1; then

        echo "SIMULATION FAILED: $TEST_NAME"

        FAIL_COUNT=$((FAIL_COUNT + 1))

        echo "FAIL - $TEST_NAME (Simulation)" >> "$REPORT"

        cat "$LOG"

        return
    fi

    # Check simulation output for explicit failures

if grep -Eiq \
    'FAIL:|TEST FAILED|TESTS FAILED|TARGETS NOT FULLY HIT|Failed checks[[:space:]]*:[[:space:]]*[1-9][0-9]*|Failed[[:space:]]*:[[:space:]]*[1-9][0-9]*' \
    "$LOG"; then
        echo "TEST FAILED: $TEST_NAME"

        FAIL_COUNT=$((FAIL_COUNT + 1))

        echo "FAIL - $TEST_NAME (Check failure output)" >> "$REPORT"

        cat "$LOG"

    else

        echo "TEST PASSED: $TEST_NAME"

        PASS_COUNT=$((PASS_COUNT + 1))

        echo "PASS - $TEST_NAME" >> "$REPORT"

    fi

}

# ==========================================
# 1. SRAM MODEL TEST
# ==========================================

run_test "SRAM MODEL" \
sram_1kb_tb \
"$SRAM_RTL/sram_1kb.sv" \
"$TB/sram_1kb_tb.sv"

# ==========================================
# 2. CONTROLLER TEST
# ==========================================

run_test "SRAM CONTROLLER" \
sram_data_memory_controller_tb \
"$SRAM_RTL/sram_1kb.sv" \
"$SRAM_RTL/sram_data_memory_controller.sv" \
"$TB/sram_data_memory_controller_tb.sv"

# ==========================================
# 3. MEMORY COMPARISON
# ==========================================

run_test "DATA MEMORY COMPARISON" \
data_memory_comparison_tb \
"$RTL/data_memory.sv" \
"$SRAM_RTL/sram_1kb.sv" \
"$SRAM_RTL/sram_data_memory_controller.sv" \
"$TB/data_memory_comparison_tb.sv"

# ==========================================
# 4. EXHAUSTIVE BYTE TEST
# ==========================================

run_test "EXHAUSTIVE SRAM TEST" \
sram_exhaustive_tb \
"$SRAM_RTL/sram_1kb.sv" \
"$SRAM_RTL/sram_data_memory_controller.sv" \
"$TB/sram_exhaustive_tb.sv"

# ==========================================
# 5. WIDTH STRESS
# ==========================================

run_test "WIDTH STRESS" \
sram_width_stress_tb \
"$SRAM_RTL/sram_1kb.sv" \
"$SRAM_RTL/sram_data_memory_controller.sv" \
"$TB/sram_width_stress_tb.sv"

# ==========================================
# 6. HANDSHAKE
# ==========================================

run_test "HANDSHAKE VERIFICATION" \
sram_handshake_tb \
"$SRAM_RTL/sram_1kb.sv" \
"$SRAM_RTL/sram_data_memory_controller.sv" \
"$TB/sram_handshake_tb.sv"

# ==========================================
# 7. SCOREBOARD
# ==========================================

run_test "SCOREBOARD VERIFICATION" \
sram_scoreboard_tb \
"$SRAM_RTL/sram_1kb.sv" \
"$SRAM_RTL/sram_data_memory_controller.sv" \
"$TB/sram_scoreboard_tb.sv"

# ==========================================
# 8. FUNCTIONAL COVERAGE
# ==========================================

run_test "FUNCTIONAL COVERAGE" \
sram_coverage_tb \
"$SRAM_RTL/sram_1kb.sv" \
"$SRAM_RTL/sram_data_memory_controller.sv" \
"$TB/sram_coverage_tb.sv"

# ==========================================
# 9. CROSS COVERAGE
# ==========================================

run_test "CROSS COVERAGE" \
sram_cross_coverage_tb \
"$SRAM_RTL/sram_1kb.sv" \
"$SRAM_RTL/sram_data_memory_controller.sv" \
"$TB/sram_cross_coverage_tb.sv"

# ==========================================
# 10. CORNER CASES
# ==========================================

run_test "CORNER CASE VERIFICATION" \
sram_corner_case_tb \
"$SRAM_RTL/sram_1kb.sv" \
"$SRAM_RTL/sram_data_memory_controller.sv" \
"$TB/sram_corner_case_tb.sv"

# ==========================================
# 11. RESET STRESS
# ==========================================

run_test "RESET STRESS" \
sram_reset_stress_tb \
"$SRAM_RTL/sram_1kb.sv" \
"$SRAM_RTL/sram_data_memory_controller.sv" \
"$TB/sram_reset_stress_tb.sv"

# ==========================================
# 12. INTEGRATED CPU TESTS
# ==========================================

run_test "BASIC SRAM CPU" \
riscv_cpu_sram_tb \
"$RTL"/*.sv \
"$SRAM_RTL/sram_1kb.sv" \
"$SRAM_RTL/sram_data_memory_controller.sv" \
"$INT_TB/riscv_cpu_sram.sv" \
"$INT_TB/riscv_cpu_sram_tb.sv"

run_test "ADVANCED SRAM CPU" \
riscv_cpu_sram_advanced_tb \
"$RTL"/*.sv \
"$SRAM_RTL/sram_1kb.sv" \
"$SRAM_RTL/sram_data_memory_controller.sv" \
"$INT_TB/riscv_cpu_sram.sv" \
"$INT_TB/riscv_cpu_sram_advanced_tb.sv"

run_test "CPU RESET RECOVERY" \
riscv_cpu_sram_reset_tb \
"$RTL"/*.sv \
"$SRAM_RTL/sram_1kb.sv" \
"$SRAM_RTL/sram_data_memory_controller.sv" \
"$INT_TB/riscv_cpu_sram.sv" \
"$INT_TB/riscv_cpu_sram_reset_tb.sv"

run_test "CPU WRITE RESET" \
riscv_cpu_sram_write_reset_tb \
"$RTL"/*.sv \
"$SRAM_RTL/sram_1kb.sv" \
"$SRAM_RTL/sram_data_memory_controller.sv" \
"$INT_TB/riscv_cpu_sram.sv" \
"$INT_TB/riscv_cpu_sram_write_reset_tb.sv"

run_test "CPU BACK TO BACK" \
riscv_cpu_sram_back_to_back_tb \
"$RTL"/*.sv \
"$SRAM_RTL/sram_1kb.sv" \
"$SRAM_RTL/sram_data_memory_controller.sv" \
"$INT_TB/riscv_cpu_sram.sv" \
"$INT_TB/riscv_cpu_sram_back_to_back_tb.sv"

run_test "CPU RANDOMIZED" \
riscv_cpu_sram_random_tb \
"$RTL"/*.sv \
"$SRAM_RTL/sram_1kb.sv" \
"$SRAM_RTL/sram_data_memory_controller.sv" \
"$INT_TB/riscv_cpu_sram.sv" \
"$INT_TB/riscv_cpu_sram_random_tb.sv"

# ==========================================
# FINAL REPORT
# ==========================================

echo ""
echo "=========================================="
echo "       REGRESSION SUMMARY"
echo "=========================================="

echo "Total tests : $TOTAL_COUNT"
echo "Passed      : $PASS_COUNT"
echo "Failed      : $FAIL_COUNT"

echo "=========================================="

{
    echo ""
    echo "=========================================="
    echo "REGRESSION SUMMARY"
    echo "=========================================="
    echo "Total tests : $TOTAL_COUNT"
    echo "Passed      : $PASS_COUNT"
    echo "Failed      : $FAIL_COUNT"
    echo "Completed   : $(date)"
} >> "$REPORT"

if [ "$FAIL_COUNT" -eq 0 ]; then

    echo ""
    echo "ALL REGRESSION TESTS PASSED!"

else

    echo ""
    echo "SOME REGRESSION TESTS FAILED!"
    echo "Check individual logs in $REPORT_DIR"

fi

echo ""
echo "Report saved at:"
echo "$REPORT"

if [ "$FAIL_COUNT" -ne 0 ]; then
    exit 1
fi

exit 0
