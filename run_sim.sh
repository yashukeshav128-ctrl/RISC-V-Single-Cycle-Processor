#!/usr/bin/env bash
set -e
cd "$(dirname "$0")"
mkdir -p sim
iverilog -g2012 -Wall -o sim/riscv_cpu_test.vvp \
  rtl/alu.sv rtl/register_file.sv rtl/instruction_decoder.sv \
  rtl/immediate_generator.sv rtl/program_counter.sv rtl/instruction_memory.sv \
  rtl/data_memory.sv rtl/riscv_cpu.sv tb/riscv_cpu_tb.sv
vvp sim/riscv_cpu_test.vvp
